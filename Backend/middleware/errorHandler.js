const logger = require('../utils/logger');
const { ERROR_CODES, createErrorResponse } = require('../constants/errorCodes');

/**
 * Centralized error-handling middleware.
 * Maps all errors to consistent error codes for the frontend.
 * 
 * Must have 4 parameters so Express recognises it as an error handler.
 * 
 * Response structure:
 * {
 *   success: false,
 *   error: {
 *     code: "ERROR_CODE",
 *     message: "User-friendly message",
 *     details: { ... optional ... }
 *   }
 * }
 */
function errorHandler(err, req, res, _next) {
  const uid = req.user?.uid || 'unknown';
  
  // Log the full error for debugging
  logger.error('Unhandled error', {
    uid,
    errorName: err.name,
    message: err.message,
    stack: err.stack,
    method: req.method,
    url: req.originalUrl,
    status: err.status
  });

  // ========================
  // Firebase Auth Errors
  // ========================
  if (err.code && err.code.startsWith('auth/')) {
    const errDef = { ...ERROR_CODES.UNAUTHORIZED, message: `Authentication error: ${err.message}` };
    return res.status(401).json(createErrorResponse(errDef));
  }

  // ========================
  // Rate Limit Errors (from express-rate-limit)
  // ========================
  if (err.status === 429 || err.message === 'Too many requests') {
    return res.status(429).json(createErrorResponse(ERROR_CODES.RATE_LIMIT_EXCEEDED));
  }

  // ========================
  // Malformed JSON Errors
  // ========================
  if (err.type === 'entity.parse.failed' || err instanceof SyntaxError && 'body' in err) {
    return res.status(400).json(createErrorResponse(ERROR_CODES.MALFORMED_JSON));
  }

  // ========================
  // Firestore/Database Errors
  // ========================
  if (err.code === 'PERMISSION_DENIED' || err.code === 'UNAUTHENTICATED') {
    return res.status(401).json(createErrorResponse(ERROR_CODES.UNAUTHORIZED));
  }

  if (err.code === 'NOT_FOUND' || err.code === 'FAILED_PRECONDITION') {
    return res.status(500).json(createErrorResponse(ERROR_CODES.FIRESTORE_ERROR, { code: err.code }));
  }

  if (err.code && (typeof err.code === 'number' || err.code.toString().match(/^\d+$/))) {
    return res.status(500).json(createErrorResponse(ERROR_CODES.FIRESTORE_ERROR, { code: err.code }));
  }

  // ========================
  // Development vs Production Errors
  // ========================
  const status = err.status || err.statusCode || 500;
  const isDev = process.env.NODE_ENV !== 'production';

  // Create a consistent error response
  let response;
  if (isDev) {
    // In development, include more details
    response = {
      success: false,
      error: {
        code: err.errorCode || ERROR_CODES.INTERNAL_SERVER_ERROR.code,
        message: err.message || ERROR_CODES.INTERNAL_SERVER_ERROR.message,
        details: err.details || null
      },
      debug: {
        name: err.name,
        stack: err.stack
      }
    };
  } else {
    // In production, be vague
    response = createErrorResponse(ERROR_CODES.INTERNAL_SERVER_ERROR);
  }

  return res.status(status).json(response);
}

module.exports = errorHandler;
