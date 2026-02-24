const express = require('express');
const jwt = require('jsonwebtoken');

const router = express.Router();

// Mock users — in production these would be in a database with hashed passwords
const MOCK_USERS = {
  driver1: { password: 'pass123', id: 'driver-001', name: 'Alice Driver' },
  driver2: { password: 'pass456', id: 'driver-002', name: 'Bob Driver' },
};

/**
 * POST /login
 * Body: { username, password }
 * Returns: { token, driver: { id, name, username } }
 */
router.post('/login', (req, res) => {
  const { username, password } = req.body;

  if (!username || !password) {
    return res.status(400).json({ error: 'Username and password are required' });
  }

  const user = MOCK_USERS[username];

  if (!user || user.password !== password) {
    return res.status(401).json({ error: 'Invalid credentials' });
  }

  const payload = {
    driverId: user.id,
    username,
    name: user.name,
  };

  const token = jwt.sign(payload, process.env.JWT_SECRET, { expiresIn: '24h' });

  return res.status(200).json({
    token,
    driver: {
      id: user.id,
      name: user.name,
      username,
    },
  });
});

module.exports = router;
