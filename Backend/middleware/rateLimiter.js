const rateLimit = require('express-rate-limit');

/**
 * Rate limiter for recommendation endpoints.
 * 100 requests per 15 minutes per IP.
 */
const recLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,   // 15 minutes
  max: 100,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: 'Too many recommendation requests, please try again later.' }
});

module.exports = { recLimiter };
