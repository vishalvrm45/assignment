const request = require('supertest');

// Set env before requiring app
process.env.JWT_SECRET = 'test_secret';
process.env.PORT = '3001';

const app = require('../src/index');

describe('POST /login', () => {
  it('returns 200 and a JWT token for valid credentials (driver1)', async () => {
    const res = await request(app)
      .post('/login')
      .send({ username: 'driver1', password: 'pass123' });

    expect(res.status).toBe(200);
    expect(res.body).toHaveProperty('token');
    expect(res.body).toHaveProperty('driver');
    expect(res.body.driver.username).toBe('driver1');
    expect(res.body.driver.id).toBe('driver-001');
  });

  it('returns 200 and a JWT token for valid credentials (driver2)', async () => {
    const res = await request(app)
      .post('/login')
      .send({ username: 'driver2', password: 'pass456' });

    expect(res.status).toBe(200);
    expect(res.body).toHaveProperty('token');
    expect(res.body.driver.username).toBe('driver2');
  });

  it('returns 401 for wrong password', async () => {
    const res = await request(app)
      .post('/login')
      .send({ username: 'driver1', password: 'wrongpass' });

    expect(res.status).toBe(401);
    expect(res.body).toHaveProperty('error');
  });

  it('returns 401 for unknown username', async () => {
    const res = await request(app)
      .post('/login')
      .send({ username: 'unknown', password: 'pass123' });

    expect(res.status).toBe(401);
    expect(res.body).toHaveProperty('error');
  });

  it('returns 400 when body is missing username', async () => {
    const res = await request(app)
      .post('/login')
      .send({ password: 'pass123' });

    expect(res.status).toBe(400);
    expect(res.body).toHaveProperty('error');
  });

  it('returns 400 when body is missing password', async () => {
    const res = await request(app)
      .post('/login')
      .send({ username: 'driver1' });

    expect(res.status).toBe(400);
    expect(res.body).toHaveProperty('error');
  });
});

describe('Auth Middleware', () => {
  it('returns 401 when Authorization header is missing', async () => {
    const res = await request(app).get('/rides');
    expect(res.status).toBe(401);
  });

  it('returns 401 for malformed token', async () => {
    const res = await request(app)
      .get('/rides')
      .set('Authorization', 'Bearer not.a.valid.token');
    expect(res.status).toBe(401);
  });

  it('returns 401 for token signed with wrong secret', async () => {
    const jwt = require('jsonwebtoken');
    const badToken = jwt.sign({ driverId: 'x' }, 'wrong_secret', { expiresIn: '1h' });

    const res = await request(app)
      .get('/rides')
      .set('Authorization', `Bearer ${badToken}`);
    expect(res.status).toBe(401);
  });
});
