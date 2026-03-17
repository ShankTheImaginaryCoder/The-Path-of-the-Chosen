const logger = require('../utils/logger');

/**
 * Centralized error-handling middleware.
 * Must have 4 parameters so Express recognises it as an error handler.
 */
function errorHandler(err, req, res, _next) {
  // Log the full error
  logger.error('Unhandled error', {
    message: err.message,
    stack: err.stack,
    method: req.method,
    url: req.originalUrl
  });

  // Firebase Auth errors
  if (err.code && err.code.startsWith('auth/')) {
    return res.status(401).json({ error: 'Authentication error: ' + err.message });
  }

  // Express-validator / validation errors
  if (err.type === 'entity.parse.failed') {
    return res.status(400).json({ error: 'Malformed JSON in request body' });
  }

  // Firestore errors
  if (err.code && (typeof err.code === 'number' || err.code.toString().match(/^\d+$/))) {
    return res.status(502).json({ error: 'Database error' });
  }

  const status = err.status || err.statusCode || 500;
  const message = process.env.NODE_ENV === 'production'
    ? 'Internal server error'
    : err.message || 'Internal server error';

  return res.status(status).json({ error: message });
}

module.exports = errorHandler;
