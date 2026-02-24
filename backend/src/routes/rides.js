const express = require('express');
const { v4: uuidv4 } = require('uuid');
const authMiddleware = require('../middleware/auth');
const { getRide, getAllRides, saveRide, getMutex } = require('../store/rideStore');

const router = express.Router();

// All ride routes require authentication
router.use(authMiddleware);

// Valid state transitions (server-side mirror of iOS state machine)
const VALID_TRANSITIONS = {
  REQUESTED: ['ACCEPTED', 'CANCELLED'],
  ACCEPTED:  ['STARTED', 'CANCELLED'],
  STARTED:   ['COMPLETED'],
  COMPLETED: [],
  CANCELLED: [],
};

/**
 * Validates a state transition. Returns error string or null.
 */
function validateTransition(ride, targetStatus) {
  const allowed = VALID_TRANSITIONS[ride.status] || [];
  if (!allowed.includes(targetStatus)) {
    return `Cannot transition from ${ride.status} to ${targetStatus}`;
  }
  return null;
}

/**
 * GET /rides?status=REQUESTED
 * Returns list of rides, optionally filtered by status.
 */
router.get('/', (req, res) => {
  const { status } = req.query;
  const rideList = getAllRides(status);
  return res.status(200).json({ rides: rideList });
});

/**
 * POST /rides/:id/accept
 * REQUESTED → ACCEPTED
 * Mutex-protected to prevent double-accept race condition.
 */
router.post('/:id/accept', async (req, res) => {
  const { id } = req.params;
  const mutex = getMutex(id);

  const release = await mutex.acquire();
  try {
    const ride = getRide(id);
    if (!ride) {
      return res.status(404).json({ error: 'Ride not found' });
    }

    if (ride.status !== 'REQUESTED') {
      return res.status(409).json({ error: 'Ride already accepted' });
    }

    const transitionError = validateTransition(ride, 'ACCEPTED');
    if (transitionError) {
      return res.status(409).json({ error: transitionError });
    }

    const updatedRide = {
      ...ride,
      status: 'ACCEPTED',
      driverId: req.user.driverId,
      updatedAt: new Date().toISOString(),
    };

    saveRide(updatedRide);
    return res.status(200).json({ ride: updatedRide });
  } finally {
    release();
  }
});

/**
 * POST /rides/:id/start
 * ACCEPTED → STARTED
 */
router.post('/:id/start', async (req, res) => {
  const { id } = req.params;
  const mutex = getMutex(id);

  const release = await mutex.acquire();
  try {
    const ride = getRide(id);
    if (!ride) {
      return res.status(404).json({ error: 'Ride not found' });
    }

    const transitionError = validateTransition(ride, 'STARTED');
    if (transitionError) {
      return res.status(409).json({ error: transitionError });
    }

    const updatedRide = {
      ...ride,
      status: 'STARTED',
      updatedAt: new Date().toISOString(),
    };

    saveRide(updatedRide);
    return res.status(200).json({ ride: updatedRide });
  } finally {
    release();
  }
});

/**
 * POST /rides/:id/complete
 * STARTED → COMPLETED
 */
router.post('/:id/complete', async (req, res) => {
  const { id } = req.params;
  const mutex = getMutex(id);

  const release = await mutex.acquire();
  try {
    const ride = getRide(id);
    if (!ride) {
      return res.status(404).json({ error: 'Ride not found' });
    }

    const transitionError = validateTransition(ride, 'COMPLETED');
    if (transitionError) {
      return res.status(409).json({ error: transitionError });
    }

    const updatedRide = {
      ...ride,
      status: 'COMPLETED',
      updatedAt: new Date().toISOString(),
    };

    saveRide(updatedRide);
    return res.status(200).json({ ride: updatedRide });
  } finally {
    release();
  }
});

/**
 * POST /rides/:id/cancel
 * REQUESTED | ACCEPTED → CANCELLED
 * Returns 409 if ride is STARTED or later.
 */
router.post('/:id/cancel', async (req, res) => {
  const { id } = req.params;
  const mutex = getMutex(id);

  const release = await mutex.acquire();
  try {
    const ride = getRide(id);
    if (!ride) {
      return res.status(404).json({ error: 'Ride not found' });
    }

    if (ride.status === 'STARTED' || ride.status === 'COMPLETED') {
      return res.status(409).json({ error: 'Cannot cancel a ride that has already started' });
    }

    const transitionError = validateTransition(ride, 'CANCELLED');
    if (transitionError) {
      return res.status(409).json({ error: transitionError });
    }

    const updatedRide = {
      ...ride,
      status: 'CANCELLED',
      updatedAt: new Date().toISOString(),
    };

    saveRide(updatedRide);
    return res.status(200).json({ ride: updatedRide });
  } finally {
    release();
  }
});

/**
 * POST /rides/:id/location
 * Appends a location point. Requires ride to be in STARTED state.
 * Body: { lat: number, lng: number }
 */
router.post('/:id/location', async (req, res) => {
  const { id } = req.params;
  const { lat, lng } = req.body;

  if (lat === undefined || lng === undefined) {
    return res.status(400).json({ error: 'lat and lng are required' });
  }

  if (typeof lat !== 'number' || typeof lng !== 'number') {
    return res.status(400).json({ error: 'lat and lng must be numbers' });
  }

  const ride = getRide(id);
  if (!ride) {
    return res.status(404).json({ error: 'Ride not found' });
  }

  if (ride.status !== 'STARTED') {
    return res.status(409).json({ error: 'Location updates only allowed for STARTED rides' });
  }

  const locationPoint = {
    lat,
    lng,
    timestamp: new Date().toISOString(),
  };

  const updatedRide = {
    ...ride,
    locations: [...ride.locations, locationPoint],
    updatedAt: new Date().toISOString(),
  };

  saveRide(updatedRide);
  return res.status(200).json({ location: locationPoint });
});

module.exports = router;
