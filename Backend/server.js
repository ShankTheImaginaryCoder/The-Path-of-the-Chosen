require('dotenv').config();

const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const compression = require('compression');
const rateLimit = require('express-rate-limit');
const logger = require('./utils/logger');
const errorHandler = require('./middleware/errorHandler');

const routes = require('./routes');

const app = express();

logger.info('🔥 SERVER.JS LOADED');

// ========================
// Global Error Catchers
// ========================

process.on('uncaughtException', (err) => {
  logger.error('Uncaught Exception', { error: err.message, stack: err.stack });
});

process.on('unhandledRejection', (err) => {
  logger.error('Unhandled Rejection', { error: err.message, stack: err.stack });
});

// ========================
// Middleware
// ========================

app.use(helmet());
app.use(compression());
app.use(express.json({ limit: '100kb' }));

// ========================
// Request Logging
// ========================

app.use((req, res, next) => {
  const start = Date.now();
  res.on('finish', () => {
    const duration = Date.now() - start;
    logger.info('Request', {
      method: req.method,
      url: req.originalUrl,
      status: res.statusCode,
      durationMs: duration,
      ip: req.ip
    });
  });
  next();
});

// ========================
// CORS
// ========================

const allowed = (process.env.ALLOWED_ORIGINS || 'http://localhost:3000')
  .split(',')
  .map(o => o.trim());

app.use(cors({
  origin: function (origin, callback) {
    if (!origin) return callback(null, true);
    if (allowed.includes(origin)) return callback(null, true);
    logger.warn('Blocked by CORS', { origin });
    return callback(null, false);
  }
}));

// ========================
// Health Route (BEFORE rate limiter)
// ========================

app.get('/api/health', (req, res) => {
  res.status(200).json({ status: 'ok' });
});

// ========================
// Global Rate Limiter
// ========================

const limiter = rateLimit({
  windowMs: (process.env.RATE_WINDOW_MS
    ? parseInt(process.env.RATE_WINDOW_MS)
    : 60) * 1000,
  max: process.env.RATE_MAX
    ? parseInt(process.env.RATE_MAX)
    : 100,
  standardHeaders: true,
  legacyHeaders: false
});

app.use(limiter);

// ========================
// Mount Routes
// ========================

app.use('/api', routes);

// ========================
// Centralized Error Handling (must be AFTER routes)
// ========================

app.use(errorHandler);

// ========================
// Start Server
// ========================

const PORT = process.env.PORT || 5000;

app.listen(PORT, () => {
  logger.info(`🚀 Server running on port ${PORT}`);
});

// Keep server alive (debug heartbeat)
setInterval(() => {
  logger.debug('💓 Server heartbeat...');
}, 30000);
