/**
 * Centralized error codes for the ML recommendation pipeline.
 * Every error from the backend is mapped to one of these codes
 * for consistent, predictable error handling on the frontend.
 */

const ERROR_CODES = {
  // ========================
  // Validation Errors (400)
  // ========================
  VALIDATION_FAILED: {
    code: 'VALIDATION_FAILED',
    status: 400,
    message: 'Request validation failed'
  },
  INVALID_GRADE_LEVEL: {
    code: 'INVALID_GRADE_LEVEL',
    status: 400,
    message: 'Grade level must be MIDDLE_SCHOOL, HIGH_SCHOOL, or UNDERGRAD'
  },
  INVALID_TIER: {
    code: 'INVALID_TIER',
    status: 400,
    message: 'Tier must be 1, 2, or 3'
  },
  MISSING_REQUIRED_FIELDS: {
    code: 'MISSING_REQUIRED_FIELDS',
    status: 400,
    message: 'One or more required fields are missing'
  },
  MALFORMED_JSON: {
    code: 'MALFORMED_JSON',
    status: 400,
    message: 'Request body contains invalid JSON'
  },

  // ========================
  // Tier Sequence Errors (400)
  // ========================
  TIER_PREREQUISITE_NOT_MET: {
    code: 'TIER_PREREQUISITE_NOT_MET',
    status: 400,
    message: 'Previous tier(s) must be completed before attempting this tier'
  },
  TIER_1_NOT_COMPLETED: {
    code: 'TIER_1_NOT_COMPLETED',
    status: 400,
    message: 'Tier 1 assessment must be completed first'
  },
  TIER_2_NOT_COMPLETED: {
    code: 'TIER_2_NOT_COMPLETED',
    status: 400,
    message: 'Tier 2 assessment must be completed before Tier 3'
  },

  // ========================
  // Authentication Errors (401)
  // ========================
  UNAUTHORIZED: {
    code: 'UNAUTHORIZED',
    status: 401,
    message: 'Authentication required'
  },
  INVALID_TOKEN: {
    code: 'INVALID_TOKEN',
    status: 401,
    message: 'Invalid or expired authentication token'
  },

  // ========================
  // Database Errors (500)
  // ========================
  FIRESTORE_ERROR: {
    code: 'FIRESTORE_ERROR',
    status: 500,
    message: 'Database operation failed'
  },
  DATA_PERSISTENCE_FAILED: {
    code: 'DATA_PERSISTENCE_FAILED',
    status: 500,
    message: 'Failed to save assessment data'
  },

  // ========================
  // ML Service Errors (502-504)
  // ========================
  ML_SERVICE_UNAVAILABLE: {
    code: 'ML_SERVICE_UNAVAILABLE',
    status: 502,
    message: 'ML service is currently unavailable'
  },
  ML_SERVICE_ERROR: {
    code: 'ML_SERVICE_ERROR',
    status: 502,
    message: 'ML service returned an error'
  },
  ML_INVALID_RESPONSE: {
    code: 'ML_INVALID_RESPONSE',
    status: 502,
    message: 'ML service returned unexpected response format'
  },
  ML_TIMEOUT: {
    code: 'ML_TIMEOUT',
    status: 504,
    message: 'ML service did not respond in time'
  },
  ML_NETWORK_ERROR: {
    code: 'ML_NETWORK_ERROR',
    status: 502,
    message: 'Failed to connect to ML service'
  },

  // ========================
  // Rate Limit Errors (429)
  // ========================
  RATE_LIMIT_EXCEEDED: {
    code: 'RATE_LIMIT_EXCEEDED',
    status: 429,
    message: 'Too many requests. Please try again later'
  },

  // ========================
  // Internal Server Errors (500)
  // ========================
  INTERNAL_SERVER_ERROR: {
    code: 'INTERNAL_SERVER_ERROR',
    status: 500,
    message: 'Internal server error'
  },
  UNEXPECTED_ERROR: {
    code: 'UNEXPECTED_ERROR',
    status: 500,
    message: 'An unexpected error occurred'
  }
};

/**
 * Create a structured error response from an error code definition.
 * 
 * @param {object} errorDef - Error code definition from ERROR_CODES
 * @param {string|object} details - Optional additional details (field errors, etc.)
 * @returns {object} Structured error response
 */
function createErrorResponse(errorDef, details = null) {
  const response = {
    success: false,
    error: {
      code: errorDef.code,
      message: errorDef.message
    }
  };

  if (details) {
    response.error.details = details;
  }

  return response;
}

module.exports = {
  ERROR_CODES,
  createErrorResponse
};
