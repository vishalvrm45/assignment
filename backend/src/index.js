require('dotenv').config();

const express = require('express');
const { seed } = require('./seed');

const authRoutes = require('./routes/auth');
const rideRoutes = require('./routes/rides');

const app = express();

// Body parsing
app.use(express.json());

// Health check
app.get('/health', (req, res) => {
  res.status(200).json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Routes
app.use('/', authRoutes);
app.use('/rides', rideRoutes);

// 404 handler
app.use((req, res) => {
  res.status(404).json({ error: `Route ${req.method} ${req.path} not found` });
});

// Global error handler
app.use((err, req, res, next) => {
  console.error('[Error]', err.message);
  res.status(500).json({ error: 'Internal server error' });
});

const PORT = process.env.PORT || 3000;

// Only start listening if this file is run directly (not imported in tests)
if (require.main === module) {
  seed();
  app.listen(PORT, () => {
    console.log(`[Server] Driver Ride Engine API running on port ${PORT}`);
  });
}

module.exports = app;
