const { Mutex } = require('async-mutex');

// In-memory ride store
const rides = new Map();

// Per-ride mutex map to prevent race conditions (e.g., double-accept)
const mutexes = new Map();

/**
 * Get or create a mutex for a given ride ID.
 */
function getMutex(rideId) {
  if (!mutexes.has(rideId)) {
    mutexes.set(rideId, new Mutex());
  }
  return mutexes.get(rideId);
}

/**
 * Get a ride by ID. Returns undefined if not found.
 */
function getRide(rideId) {
  return rides.get(rideId);
}

/**
 * Get all rides, optionally filtered by status.
 */
function getAllRides(status) {
  const all = Array.from(rides.values());
  if (status) {
    return all.filter(r => r.status === status.toUpperCase());
  }
  return all;
}

/**
 * Save (upsert) a ride.
 */
function saveRide(ride) {
  rides.set(ride.id, ride);
}

/**
 * Seed the store with initial ride data.
 */
function seedRides(initialRides) {
  initialRides.forEach(ride => {
    rides.set(ride.id, ride);
  });
}

/**
 * Reset the store (used in tests).
 */
function resetStore() {
  rides.clear();
  mutexes.clear();
}

module.exports = {
  getRide,
  getAllRides,
  saveRide,
  seedRides,
  resetStore,
  getMutex,
};
