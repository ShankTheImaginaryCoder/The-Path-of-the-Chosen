const Joi = require('joi');
const logger = require('../utils/logger');
const { ERROR_CODES } = require('../constants/errorCodes');

// ========================
// Configuration
// ========================

const ML_BASE_URL = process.env.ML_BASE_URL || 'https://the-path-of-the-chosen.vercel.app';
const ML_TIMEOUT_MS = process.env.ML_TIMEOUT_MS ? parseInt(process.env.ML_TIMEOUT_MS) : 120000;
const ML_MAX_RETRIES = parseInt(process.env.ML_MAX_RETRIES || '2');
const ML_RETRY_DELAY_MS = 500;

// ========================
// Per-Tier ML Endpoint Mapping
// ========================

const TIER_ENDPOINTS = {
  1: '/api/v1/recommend',
  2: '/api/v2/recommend',
  3: '/api/v3/recommend'
};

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

// ================================================================
// OUTPUT VALIDATION SCHEMAS — Tier-specific Joi definitions
// Built from the user's exact V1, V2, V3 example outputs
// ================================================================

// --- Shared sub-schemas ---

const commonInsightsSchema = Joi.object({
  personality_summary: Joi.string().required(),
  red_flags: Joi.array().items(Joi.string()).required(),
  disclaimer: Joi.string().required()
}).unknown(false);

const examSuggestionSchema = Joi.object({
  exam_name: Joi.string().required(),
  confidence_score: Joi.number().min(0).max(100).required(),
  note: Joi.string().required()
}).unknown(false);

// --- V1 recommendation blocks ---

const v1RecommendationBlock = Joi.object({
  pathway_suggestions: Joi.array().items(Joi.string()).required(),
  exam_suggestions: Joi.array().items(examSuggestionSchema).required(),
  recommended_careers: Joi.array().items(Joi.string()).required(),
  rationale: Joi.string().required()
}).unknown(false);

// V1 inner response (inside { status, response } wrapper)
const v1InnerSchema = Joi.object({
  user_id: Joi.string().required(),
  timestamp: Joi.string().required(),
  grade_level: Joi.string().valid('MIDDLE_SCHOOL', 'HIGH_SCHOOL', 'UNDERGRAD').required(),
  common_insights: commonInsightsSchema.required(),
  middle_school_recommendations: v1RecommendationBlock.allow(null).default(null),
  high_school_recommendations: v1RecommendationBlock.allow(null).default(null),
  undergrad_recommendations: v1RecommendationBlock.allow(null).default(null)
}).unknown(false);

// V1 top-level wrapper
const v1OutputSchema = Joi.object({
  status: Joi.string().valid('success').required(),
  response: v1InnerSchema.required()
}).unknown(false);

// --- V2 / V3 recommendation blocks ---

const streamSuggestionSchema = Joi.object({
  stream: Joi.string().required(),
  favorability_percentage: Joi.number().min(0).max(100).required()
}).unknown(false);

const careerCardSchema = Joi.object({
  title: Joi.string().required(),
  salary_estimate: Joi.string().required(),
  description: Joi.string().required(),
  skills_alignment: Joi.string().required(),
  family_compatibility_score: Joi.number().min(0).max(100).required()
}).unknown(false);

const v2MiddleSchoolBlock = Joi.object({
  stream_suggestions: Joi.array().items(streamSuggestionSchema).required(),
  career_cards: Joi.array().items(careerCardSchema).required(),
  rationale: Joi.string().required()
}).unknown(false);

const v2HighSchoolBlock = Joi.object({
  pathway_suggestions: Joi.array().items(Joi.string()).required(),
  exam_suggestions: Joi.array().items(examSuggestionSchema).required(),
  recommended_careers: Joi.array().items(Joi.string()).required(),
  rationale: Joi.string().required()
}).unknown(false);

const v2UndergradBlock = Joi.object({
  domain_focus: Joi.string().required(),
  recommended_careers: Joi.array().items(Joi.string()).required(),
  skills_needed: Joi.array().items(Joi.string()).required(),
  pathway_next_step: Joi.string().required(),
  rationale: Joi.string().required()
}).unknown(false);

// V2/V3 are flat objects (no wrapper)
const v2v3OutputSchema = Joi.object({
  user_id: Joi.string().required(),
  timestamp: Joi.string().required(),
  grade_level: Joi.string().valid('MIDDLE_SCHOOL', 'HIGH_SCHOOL', 'UNDERGRAD').required(),
  common_insights: commonInsightsSchema.required(),
  middle_school_recommendations: v2MiddleSchoolBlock.allow(null).default(null),
  high_school_recommendations: v2HighSchoolBlock.allow(null).default(null),
  undergrad_recommendations: v2UndergradBlock.allow(null).default(null)
}).unknown(false);

// ========================
// Build strict ML payload
// ========================

/**
 * Build the exact payload the ML model expects.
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
    tier_data: null
  };

  // Attach only the data for the requested tier
  if (currentTier === 1 && composedData.tier_1_data) {
    payload.tier_data = composedData.tier_1_data;
  } else if (currentTier === 2 && composedData.tier_2_data) {
    payload.tier_data = composedData.tier_2_data;
  } else if (currentTier === 3 && composedData.tier_3_data) {
    payload.tier_data = composedData.tier_3_data;
  }

  logger.info('ML payload constructed (independent tier)', {
    uid,
    grade_level: gradeLevel,
    tier: currentTier,
    has_tier_data: !!payload.tier_data
  });

  return payload;
}

// ========================
// Validate ML OUTPUT (tier-specific)
// ========================

/**
 * Validate the ML model's response against the correct tier-specific output schema.
 *
 * - Tier 1 (V1): ML returns { status: "success", response: { ... } }
 *     → Validates wrapper + inner, returns the INNER response object
 * - Tier 2 (V2) / Tier 3 (V3): ML returns flat { user_id, ... }
 *     → Validates directly, returns as-is
 *
 * Also verifies the correct grade-level recommendation block is populated.
 *
 * @param {number} tierNumber — 1, 2, or 3
 * @param {object} response — parsed JSON from ML
 * @param {string} expectedGradeLevel
 * @returns {object} validated, UNWRAPPED response data
 * @throws {MLValidationError} if validation fails
 */
function validateMLOutput(tierNumber, response, expectedGradeLevel) {
  if (!response || typeof response !== 'object') {
    logger.error('ML response is not an object', {
      responseType: typeof response,
      response: String(response).substring(0, 200)
    });
    throw new MLValidationError('ML service returned invalid response type');
  }

  let schema;
  let dataToValidate;

  if (tierNumber === 1) {
    // V1: Validate the wrapper { status, response }
    schema = v1OutputSchema;
    dataToValidate = response;
  } else {
    // V2/V3: Validate flat object directly
    schema = v2v3OutputSchema;
    dataToValidate = response;
  }

  const { error, value } = schema.validate(dataToValidate, {
    abortEarly: false,
    stripUnknown: true
  });

  if (error) {
    const validationErrors = error.details.map(d => ({
      field: d.path.join('.'),
      message: d.message,
      type: d.type
    }));

    logger.error('ML output validation failed', {
      tier: tierNumber,
      grade_level: expectedGradeLevel,
      errorCount: validationErrors.length,
      errors: validationErrors.slice(0, 5)
    });

    throw new MLValidationError(
      `ML V${tierNumber} response does not match expected output schema`,
      validationErrors
    );
  }

  // Extract the inner data — for V1 unwrap from { status, response }
  const innerData = tierNumber === 1 ? value.response : value;

  // Verify only the correct recommendation block is populated
  const gradeMap = {
    'MIDDLE_SCHOOL': 'middle_school_recommendations',
    'HIGH_SCHOOL': 'high_school_recommendations',
    'UNDERGRAD': 'undergrad_recommendations'
  };

  const expectedKey = gradeMap[expectedGradeLevel];
  if (expectedKey && !innerData[expectedKey]) {
    logger.error('ML response missing expected recommendation block', {
      tier: tierNumber,
      expected: expectedKey,
      grade_level: expectedGradeLevel,
      provided_blocks: Object.keys(innerData).filter(k =>
        k.includes('recommendations') && innerData[k] !== null
      )
    });
    throw new MLValidationError(
      `ML V${tierNumber} response missing ${expectedKey} for grade_level ${expectedGradeLevel}`
    );
  }

  logger.info('ML output validated successfully', {
    tier: tierNumber,
    uid: innerData.user_id,
    grade_level: expectedGradeLevel
  });

  return innerData;
}

// ========================
// Call ML service with timeout + retry + exponential backoff
// ========================

/**
 * Make an HTTP POST to the correct versioned ML endpoint with timeout and retry logic.
 *
 * @param {object} payload — the ML-ready payload
 * @param {string} uid — user ID for logging
 * @param {number} tierNumber — 1, 2, or 3 (determines which endpoint to call)
 * @returns {object} parsed JSON response from ML
 * @throws {MLTimeoutError|MLServiceError}
 */
async function callML(payload, uid = payload.user_id, tierNumber = 1) {
  const tierPath = TIER_ENDPOINTS[tierNumber];
  if (!tierPath) {
    throw new MLServiceError(`Invalid tier number: ${tierNumber}`);
  }

  const endpoint = `${ML_BASE_URL}${tierPath}`;
  let lastError = null;

  logger.info('ML service call starting', {
    uid,
    endpoint,
    tier: tierNumber,
    attempt: 'init'
  });

  for (let attempt = 1; attempt <= ML_MAX_RETRIES + 1; attempt++) {
    try {
      if (attempt > 1) {
        const backoffMs = ML_RETRY_DELAY_MS * (attempt - 1);
        logger.info('ML service retrying', {
          uid,
          attempt,
          backoffMs,
          maxAttempts: ML_MAX_RETRIES + 1
        });
        await new Promise(resolve => setTimeout(resolve, backoffMs));
      }

      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), ML_TIMEOUT_MS);

      let response;
      try {
        response = await fetch(endpoint, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'User-Agent': 'The-Path-of-the-Chosen/Backend/2.0'
          },
          body: JSON.stringify(payload),
          signal: controller.signal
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
          tier: tierNumber,
          status: response.status,
          statusText: response.statusText,
          bodyPreview: errorBody.substring(0, 500)
        });

        // Retry on 5xx errors; fail immediately on 4xx
        if (response.status >= 500 && attempt <= ML_MAX_RETRIES) {
          lastError = new MLServiceError(
            `ML V${tierNumber} service returned HTTP ${response.status}`,
            ERROR_CODES.ML_SERVICE_ERROR.code
          );
          continue;
        }

        throw new MLServiceError(
          `ML V${tierNumber} service returned HTTP ${response.status}: ${errorBody.substring(0, 200)}`,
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
          tier: tierNumber,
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
        tier: tierNumber,
        gradeLevel: result.grade_level || result?.response?.grade_level
      });

      return result;

    } catch (err) {
      lastError = err;

      // Timeout — retry
      if (err.name === 'AbortError') {
        logger.warn('ML service timeout', {
          uid,
          attempt,
          tier: tierNumber,
          timeoutMs: ML_TIMEOUT_MS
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
          tier: tierNumber,
          errorCode: err.code,
          errorMessage: err.message
        });

        if (attempt <= ML_MAX_RETRIES) {
          lastError = new MLServiceError(
            `Network error connecting to ML V${tierNumber}: ${err.message}`,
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

      // Unknown error
      logger.error('ML service unknown error', {
        uid,
        attempt,
        tier: tierNumber,
        errorName: err.name,
        errorMessage: err.message
      });
      throw new MLServiceError(
        `Unexpected error calling ML V${tierNumber}: ${err.message}`,
        ERROR_CODES.ML_SERVICE_ERROR.code
      );
    }
  }

  // All retries exhausted
  logger.error('ML service all retries exhausted', {
    uid,
    tier: tierNumber,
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
  validateMLOutput,
  callML,
  MLServiceError,
  MLTimeoutError,
  MLValidationError
};
