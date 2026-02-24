const request = require('supertest');
const jwt = require('jsonwebtoken');

// Set env before requiring app
process.env.JWT_SECRET = 'test_secret';
process.env.PORT = '3002';

const app = require('../src/index');
const { resetStore, saveRide } = require('../src/store/rideStore');
const { v4: uuidv4 } = require('uuid');

// Helper: generate a valid JWT token for tests
function makeToken(driverId = 'driver-001') {
  return jwt.sign({ driverId, username: 'driver1' }, 'test_secret', { expiresIn: '1h' });
}

// Helper: create a ride with given status
function makeRide(overrides = {}) {
  return {
    id: uuidv4(),
    status: 'REQUESTED',
    driverId: null,
    pickup: { lat: 37.77, lng: -122.41, address: 'Pickup Addr' },
    dropoff: { lat: 37.78, lng: -122.40, address: 'Dropoff Addr' },
    locations: [],
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
    ...overrides,
  };
}

beforeEach(() => {
  resetStore();
});

describe('GET /rides', () => {
  it('returns empty list when no rides', async () => {
    const token = makeToken();
    const res = await request(app)
      .get('/rides')
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.rides).toEqual([]);
  });

  it('returns all rides without status filter', async () => {
    const ride1 = makeRide({ status: 'REQUESTED' });
    const ride2 = makeRide({ status: 'ACCEPTED' });
    saveRide(ride1);
    saveRide(ride2);

    const token = makeToken();
    const res = await request(app)
      .get('/rides')
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.rides).toHaveLength(2);
  });

  it('filters rides by status=REQUESTED', async () => {
    const ride1 = makeRide({ status: 'REQUESTED' });
    const ride2 = makeRide({ status: 'ACCEPTED' });
    saveRide(ride1);
    saveRide(ride2);

    const token = makeToken();
    const res = await request(app)
      .get('/rides?status=REQUESTED')
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.rides).toHaveLength(1);
    expect(res.body.rides[0].status).toBe('REQUESTED');
  });
});

describe('POST /rides/:id/accept', () => {
  it('transitions REQUESTED → ACCEPTED successfully', async () => {
    const ride = makeRide({ status: 'REQUESTED' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/accept`)
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.ride.status).toBe('ACCEPTED');
    expect(res.body.ride.driverId).toBe('driver-001');
  });

  it('returns 409 when ride is already ACCEPTED', async () => {
    const ride = makeRide({ status: 'ACCEPTED', driverId: 'driver-002' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/accept`)
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(409);
    expect(res.body.error).toBe('Ride already accepted');
  });

  it('returns 404 for unknown ride ID', async () => {
    const token = makeToken();
    const res = await request(app)
      .post('/rides/non-existent-id/accept')
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(404);
  });

  it('prevents double-accept via concurrent requests', async () => {
    const ride = makeRide({ status: 'REQUESTED' });
    saveRide(ride);

    const token1 = makeToken('driver-001');
    const token2 = makeToken('driver-002');

    // Fire two accept requests simultaneously
    const [res1, res2] = await Promise.all([
      request(app).post(`/rides/${ride.id}/accept`).set('Authorization', `Bearer ${token1}`),
      request(app).post(`/rides/${ride.id}/accept`).set('Authorization', `Bearer ${token2}`),
    ]);

    const statuses = [res1.status, res2.status];
    // Exactly one should succeed (200) and one should fail (409)
    expect(statuses).toContain(200);
    expect(statuses).toContain(409);
  });
});

describe('POST /rides/:id/start', () => {
  it('transitions ACCEPTED → STARTED successfully', async () => {
    const ride = makeRide({ status: 'ACCEPTED', driverId: 'driver-001' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/start`)
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.ride.status).toBe('STARTED');
  });

  it('returns 409 when ride is REQUESTED (not yet accepted)', async () => {
    const ride = makeRide({ status: 'REQUESTED' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/start`)
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(409);
  });
});

describe('POST /rides/:id/complete', () => {
  it('transitions STARTED → COMPLETED successfully', async () => {
    const ride = makeRide({ status: 'STARTED', driverId: 'driver-001' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/complete`)
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.ride.status).toBe('COMPLETED');
  });

  it('returns 409 when ride is not STARTED', async () => {
    const ride = makeRide({ status: 'ACCEPTED', driverId: 'driver-001' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/complete`)
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(409);
  });
});

describe('POST /rides/:id/cancel', () => {
  it('cancels a REQUESTED ride', async () => {
    const ride = makeRide({ status: 'REQUESTED' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/cancel`)
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.ride.status).toBe('CANCELLED');
  });

  it('cancels an ACCEPTED ride', async () => {
    const ride = makeRide({ status: 'ACCEPTED', driverId: 'driver-001' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/cancel`)
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.ride.status).toBe('CANCELLED');
  });

  it('returns 409 when trying to cancel a STARTED ride', async () => {
    const ride = makeRide({ status: 'STARTED', driverId: 'driver-001' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/cancel`)
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(409);
    expect(res.body.error).toContain('Cannot cancel');
  });

  it('returns 409 when trying to cancel a COMPLETED ride', async () => {
    const ride = makeRide({ status: 'COMPLETED', driverId: 'driver-001' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/cancel`)
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(409);
  });
});

describe('POST /rides/:id/location', () => {
  it('appends location to STARTED ride', async () => {
    const ride = makeRide({ status: 'STARTED', driverId: 'driver-001' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/location`)
      .set('Authorization', `Bearer ${token}`)
      .send({ lat: 37.77, lng: -122.41 });

    expect(res.status).toBe(200);
    expect(res.body.location).toHaveProperty('lat', 37.77);
    expect(res.body.location).toHaveProperty('lng', -122.41);
    expect(res.body.location).toHaveProperty('timestamp');
  });

  it('returns 409 for non-STARTED ride', async () => {
    const ride = makeRide({ status: 'ACCEPTED', driverId: 'driver-001' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/location`)
      .set('Authorization', `Bearer ${token}`)
      .send({ lat: 37.77, lng: -122.41 });

    expect(res.status).toBe(409);
  });

  it('returns 400 when lat/lng are missing', async () => {
    const ride = makeRide({ status: 'STARTED', driverId: 'driver-001' });
    saveRide(ride);

    const token = makeToken();
    const res = await request(app)
      .post(`/rides/${ride.id}/location`)
      .set('Authorization', `Bearer ${token}`)
      .send({});

    expect(res.status).toBe(400);
  });

  it('returns 404 for unknown ride ID', async () => {
    const token = makeToken();
    const res = await request(app)
      .post('/rides/non-existent-id/location')
      .set('Authorization', `Bearer ${token}`)
      .send({ lat: 37.77, lng: -122.41 });

    expect(res.status).toBe(404);
  });
});
