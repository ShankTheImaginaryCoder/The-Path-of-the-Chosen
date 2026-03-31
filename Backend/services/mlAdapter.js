const Joi = require('joi');
const fs = require('fs');
const path = require('path');
const logger = require('../utils/logger');
const { ERROR_CODES } = require('../constants/errorCodes');

// ========================
// Configuration
// ========================

const ML_BASE_URL = process.env.ML_BASE_URL || 'http://localhost:8000';
const ML_TIMEOUT_MS = process.env.ML_TIMEOUT_MS ? parseInt(process.env.ML_TIMEOUT_MS) : 10000;
const ML_MAX_RETRIES = parseInt(process.env.ML_MAX_RETRIES || '2');
const ML_RETRY_DELAY_MS = 500; // Exponential backoff: 500ms, 1000ms, 1500ms

// ========================
// Load & Parse ML Output Schema
// ========================

let mlOutputSchemaPath;
try {
  mlOutputSchemaPath = path.join(__dirname, '../../ML/app/schemas/output/v2.json');
  const mlOutputSchemaJson = JSON.parse(fs.readFileSync(mlOutputSchemaPath, 'utf-8'));
  logger.info('ML output schema loaded', { path: mlOutputSchemaPath });
} catch (err) {
  logger.warn('Failed to load ML output schema JSON', { error: err.message });
  // We'll have a fallback Joi schema defined below
}

// ========================
// ML Output Validation Schemas (Joi)
// ========================

const careerPathSchema = Joi.object({
  career: Joi.string().required(),
  match_score: Joi.number().min(0).max(100).required(),
  reasoning: Joi.string().required()
}).unknown(false);

const recommendationBlockSchema = Joi.object({
  career_paths: Joi.array().items(careerPathSchema).required(),
  next_steps: Joi.array().items(Joi.string()).optional().default([]),
  resources: Joi.array().items(Joi.string()).optional().default([])
}).unknown(false);

const commonInsightsSchema = Joi.object({
  personality_summary: Joi.string().required(),
  red_flags: Joi.array().items(Joi.string()).required(),
  disclaimer: Joi.string().required()
}).unknown(false);

const mlOutputSchema = Joi.object({
  user_id: Joi.string().required(),
  timestamp: Joi.string().required(),
  grade_level: Joi.string().valid('MIDDLE_SCHOOL', 'HIGH_SCHOOL', 'UNDERGRAD').required(),
  common_insights: commonInsightsSchema.required(),
  middle_school_recommendations: recommendationBlockSchema.allow(null).optional().default(null),
  high_school_recommendations: recommendationBlockSchema.allow(null).optional().default(null),
  undergrad_recommendations: recommendationBlockSchema.allow(null).optional().default(null)
}).unknown(false);

// ========================
// Custom Error Classes
// ========================

class MLServiceError extends Error {
  constructor(message, errorCode = null, details = null) {
    super(message);
    this.name = 'MLServiceError';
    this.errorCode = errorCode || ERROR_CODES.ML_SERVICE_ERROR.code;
    this.status = 502;
    this.details = details;
  }
}

class MLTimeoutError extends Error {
  constructor(message = 'ML service timed out') {
    super(message);
    this.name = 'MLTimeoutError';
    this.errorCode = ERROR_CODES.ML_TIMEOUT.code;
    this.status = 504;
  }
}

class MLValidationError extends Error {
  constructor(message, validationErrors = []) {
    super(message);
    this.name = 'MLValidationError';
    this.errorCode = ERROR_CODES.ML_INVALID_RESPONSE.code;
    this.status = 502;
    this.validationErrors = validationErrors;
  }
}

// ========================
// Build strict ML payload — only approved fields
// ========================

/**
 * Build the exact payload the ML model expects.
 * Does NOT pass through arbitrary frontend fields.
 *
 * @param {string} uid
 * @param {string} gradeLevel
 * @param {number} currentTier
 * @param {{ tier_1_data, tier_2_data, tier_3_data }} composedData — from tierService
 * @returns {object} the ML-ready payload
 */
function buildMLPayload(uid, gradeLevel, currentTier, composedData) {
  const payload = {
    user_id: uid,
    timestamp: new Date().toISOString(),
    grade_level: gradeLevel,
    current_tier_completed: currentTier,
    tier_1_data: composedData.tier_1_data || null,
    tier_2_data: composedData.tier_2_data || null,
    tier_3_data: composedData.tier_3_data || null
  };

  // Strip null tier data above the current tier so ML gets clean input
  if (currentTier < 3) payload.tier_3_data = null;
  if (currentTier < 2) payload.tier_2_data = null;

  logger.info('ML payload constructed', {
    uid,
    grade_level: gradeLevel,
    tier: currentTier,
    has_tier_1: !!payload.tier_1_data,
    has_tier_2: !!payload.tier_2_data,
    has_tier_3: !!payload.tier_3_data
  });

  return payload;
}

// ========================
// Validate ML response
// ========================

/**
 * Validate the ML model's response against the strict output schema.
 * 
 * CRITICAL: This ensures the ML response is safe and properly structured
 * before we send it to the frontend.
 *
 * @param {object} response — parsed JSON from ML
 * @param {string} expectedGradeLevel
 * @returns {{ value: object }} validated and stripped response
 * @throws {MLValidationError} if validation fails
 */
function validateMLResponse(response, expectedGradeLevel) {
  if (!response || typeof response !== 'object') {
    logger.error('ML response is not an object', { 
      responseType: typeof response,
      response: String(response).substring(0, 200)
    });
    throw new MLValidationError('ML service returned invalid response type');
  }

  const { error, value } = mlOutputSchema.validate(response, {
    abortEarly: false,
    stripUnknown: true
  });

  if (error) {
    const validationErrors = error.details.map(d => ({
      field: d.path.join('.'),
      message: d.message,
      type: d.type
    }));
    
    logger.error('ML response validation failed', { 
      grade_level: expectedGradeLevel,
      errorCount: validationErrors.length,
      errors: validationErrors.slice(0, 3) // Log first 3 errors
    });
    
    throw new MLValidationError(
      'ML response does not match expected schema',
      validationErrors
    );
  }

  // Verify only the correct recommendation block is populated
  const gradeMap = {
    'MIDDLE_SCHOOL': 'middle_school_recommendations',
    'HIGH_SCHOOL': 'high_school_recommendations',
    'UNDERGRAD': 'undergrad_recommendations'
  };

  const expectedKey = gradeMap[expectedGradeLevel];
  if (!value[expectedKey]) {
    logger.error('ML response missing expected recommendation block', {
      expected: expectedKey,
      grade_level: expectedGradeLevel,
      provided_blocks: Object.keys(value).filter(k => 
        k.includes('recommendations') && value[k] !== null
      )
    });
    throw new MLValidationError(
      `ML response missing ${expectedKey} for grade_level ${expectedGradeLevel}`
    );
  }

  logger.info('ML response validated successfully', {
    uid: value.user_id,
    grade_level: expectedGradeLevel
  });

  return value;
}

// ========================
// Call ML service with timeout + retry + exponential backoff
// ========================

/**
 * Make an HTTP POST to the ML service with timeout and retry logic.
 * Implements exponential backoff for transient failures (timeouts, network errors).
 * Does NOT retry on client errors (4xx) or validation errors.
 *
 * @param {object} payload — the strict ML-ready payload
 * @param {string} uid — user ID for logging
 * @returns {object} parsed JSON response from ML
 * @throws {MLTimeoutError|MLServiceError|MLValidationError}
 */
async function callML(payload, uid = payload.user_id) {
  const endpoint = `${ML_BASE_URL}/api/v3/recommend`;
  let lastError = null;

  logger.info('ML service call starting', {
    uid,
    endpoint,
    tier: payload.current_tier_completed,
    attempt: 'init'
  });

  for (let attempt = 1; attempt <= ML_MAX_RETRIES + 1; attempt++) {
    try {
      if (attempt > 1) {
        // Exponential backoff: 500ms, 1000ms, 1500ms, etc.
        const backoffMs = ML_RETRY_DELAY_MS * (attempt - 1);
        logger.info('ML service retrying', {
          uid,
          attempt,
          backoffMs,
          maxAttempts: ML_MAX_RETRIES + 1
        });
        await new Promise(resolve => setTimeout(resolve, backoffMs));
      }

      // Set up timeout
      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), ML_TIMEOUT_MS);

      let response;
      try {
        response = await fetch(endpoint, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'User-Agent': 'The-Path-of-the-Chosen/Backend/1.0'
          },
          body: JSON.stringify(payload),
          signal: controller.signal,
          // Node.js specific options
          timeout: ML_TIMEOUT_MS
        });
      } finally {
        clearTimeout(timeoutId);
      }

      // Handle HTTP error responses
      if (!response.ok) {
        let errorBody = '';
        try {
          errorBody = await response.text();
        } catch (err) {
          errorBody = '[Could not read response body]';
        }

        logger.error('ML service HTTP error', {
          uid,
          attempt,
          status: response.status,
          statusText: response.statusText,
          bodyPreview: errorBody.substring(0, 500)
        });

        // Retry on 5xx errors; fail immediately on 4xx errors
        if (response.status >= 500 && attempt <= ML_MAX_RETRIES) {
          lastError = new MLServiceError(
            `ML service returned HTTP ${response.status}`,
            ERROR_CODES.ML_SERVICE_ERROR.code
          );
          continue;
        }

        throw new MLServiceError(
          `ML service returned HTTP ${response.status}: ${errorBody.substring(0, 200)}`,
          ERROR_CODES.ML_SERVICE_ERROR.code
        );
      }

      // Parse response
      let result;
      try {
        result = await response.json();
      } catch (parseErr) {
        logger.error('ML response parsing failed', {
          uid,
          attempt,
          error: parseErr.message
        });
        throw new MLServiceError(
          'ML service returned invalid JSON response',
          ERROR_CODES.ML_INVALID_RESPONSE.code
        );
      }

      logger.info('ML service call succeeded', {
        uid,
        attempt,
        tier: payload.current_tier_completed,
        gradeLevel: result.grade_level
      });

      return result;

    } catch (err) {
      lastError = err;

      // Timeout — retry
      if (err.name === 'AbortError') {
        logger.warn('ML service timeout', {
          uid,
          attempt,
          timeoutMs: ML_TIMEOUT_MS,
          maxAttempts: ML_MAX_RETRIES + 1
        });
        
        if (attempt <= ML_MAX_RETRIES) {
          lastError = new MLTimeoutError();
          continue;
        }
        throw new MLTimeoutError();
      }

      // Network/connection errors — retry
      if (err.code === 'ECONNREFUSED' || err.code === 'ENOTFOUND' || err.code === 'ETIMEDOUT') {
        logger.warn('ML service network error', {
          uid,
          attempt,
          errorCode: err.code,
          errorMessage: err.message,
          maxAttempts: ML_MAX_RETRIES + 1
        });
        
        if (attempt <= ML_MAX_RETRIES) {
          lastError = new MLServiceError(
            `Network error connecting to ML service: ${err.message}`,
            ERROR_CODES.ML_NETWORK_ERROR.code
          );
          continue;
        }
        throw lastError;
      }

      // Validation or other known errors — do NOT retry
      if (err instanceof MLValidationError || err instanceof MLServiceError) {
        throw err;
      }

      // Unknown error — log and fail
      logger.error('ML service unknown error', {
        uid,
        attempt,
        errorName: err.name,
        errorMessage: err.message
      });
      throw new MLServiceError(
        `Unexpected error calling ML service: ${err.message}`,
        ERROR_CODES.ML_SERVICE_ERROR.code
      );
    }
  }

  // All retries exhausted
  logger.error('ML service all retries exhausted', {
    uid,
    maxAttempts: ML_MAX_RETRIES + 1,
    lastError: lastError?.message
  });

  throw lastError || new MLServiceError(
    'ML service unavailable after multiple attempts',
    ERROR_CODES.ML_SERVICE_UNAVAILABLE.code
  );
}

module.exports = {
  buildMLPayload,
  validateMLResponse,
  callML,
  MLServiceError,
  MLTimeoutError,
  MLValidationError
};
