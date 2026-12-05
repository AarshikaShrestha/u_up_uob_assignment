require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');
const { initSchema } = require('./database/db');
const seed = require('./database/seed');

const authRoutes = require('./routes/authRoutes');
const alarmRoutes = require('./routes/alarmRoutes');
const statsRoutes = require('./routes/statsRoutes');

const app = express();
const PORT = process.env.PORT || 5000;

// Middleware
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Health Check
app.get('/api/health', (req, res) => {
  res.json({
    status: 'healthy',
    app: 'U Up? Mobile Application Backend',
    version: '1.0.0',
    timestamp: new Date().toISOString()
  });
});

// Mount Routes
app.use('/api/auth', authRoutes);
app.use('/api/alarms', alarmRoutes);
app.use('/api/stats', statsRoutes);

// 404 Handler
app.use((req, res) => {
  res.status(404).json({ success: false, message: 'Endpoint not found' });
});

// Error Handler
app.use((err, req, res, next) => {
  console.error('Unhandled server error:', err);
  res.status(500).json({ success: false, message: 'Internal server error', error: err.message });
});

// Start Server
const startServer = async () => {
  try {
    await initSchema();
    await seed();

    app.listen(PORT, '0.0.0.0', () => {
      console.log(`===============================================`);
      console.log(`🚀 U Up? API Server running on port ${PORT}`);
      console.log(`📡 Local URL:   http://localhost:${PORT}`);
      console.log(`🌐 Network URL: http://0.0.0.0:${PORT}`);
      console.log(`💾 SQL Database: MySQL (${process.env.DB_NAME || 'u_up_db'} on ${process.env.DB_HOST || 'localhost'}:${process.env.DB_PORT || 3306})`);
      console.log(`===============================================`);
    });
  } catch (error) {
    console.error('Failed to initialize server:', error);
    process.exit(1);
  }
};

startServer();

module.exports = app;
