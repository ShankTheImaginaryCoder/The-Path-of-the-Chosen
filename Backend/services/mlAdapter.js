const Joi = require('joi');
const logger = require('../utils/logger');
const { ERROR_CODES } = require('../constants/errorCodes');

// ========================
// Configuration
// ========================

const ML_BASE_URL = process.env.ML_BASE_URL || 'https://the-path-of-the-chosen.vercel.app';
const ML_TIMEOUT_MS = process.env.ML_TIMEOUT_MS ? parseInt(process.env.ML_TIMEOUT_MS) : 180000;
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

// --- Shared Sub-Schemas ---
const commonInsightsSchema = Joi.object({
  personality_summary: Joi.string().allow(null, '').optional(),
  red_flags: Joi.array().items(Joi.string()).allow(null).optional(),
  disclaimer: Joi.string().allow(null, '').optional()
}).unknown(true);

const examSuggestionSchema = Joi.object({
  exam_name: Joi.string().allow(null, '').optional(),
  confidence_score: Joi.number().min(0).max(100).allow(null).optional(),
  note: Joi.string().allow(null, '').optional()
}).unknown(true);

const streamSuggestionSchema = Joi.object({
  stream: Joi.string().allow(null, '').optional(),
  favorability_percentage: Joi.number().min(0).max(100).allow(null).optional(),
  reason: Joi.string().allow(null, '').optional()
}).unknown(true);

const careerCardSchema = Joi.object({
  title: Joi.string().allow(null, '').optional(),
  salary_estimate: Joi.string().allow(null, '').optional(),
  description: Joi.string().allow(null, '').optional(),
  skills_alignment: Joi.string().allow(null, '').optional(),
  family_compatibility_score: Joi.number().min(0).max(100).allow(null).optional(),
  growth_potential: Joi.string().allow(null, '').optional(),
  market_demand: Joi.string().allow(null, '').optional()
}).unknown(true);

// --- Grade Level Blocks ---
const middleSchoolBlock = Joi.object({
  stream_suggestions: Joi.array().items(streamSuggestionSchema).allow(null).optional(),
  career_cards: Joi.array().items(careerCardSchema).allow(null).optional(),
  action_items: Joi.array().items(Joi.string()).allow(null).optional(),
  rationale: Joi.string().allow(null, '').optional()
}).unknown(true);

const highSchoolBlock = Joi.object({
  pathway_suggestions: Joi.array().items(Joi.string()).allow(null).optional(),
  exam_suggestions: Joi.array().items(examSuggestionSchema).allow(null).optional(),
  recommended_careers: Joi.array().items(Joi.string()).allow(null).optional(),
  action_items: Joi.array().items(Joi.string()).allow(null).optional(),
  rationale: Joi.string().allow(null, '').optional()
}).unknown(true);

const undergradBlock = Joi.object({
  domain_focus: Joi.string().allow(null, '').optional(),
  recommended_careers: Joi.array().items(Joi.string()).allow(null).optional(),
  skills_needed: Joi.array().items(Joi.string()).allow(null).optional(),
  certifications: Joi.array().items(Joi.string()).allow(null).optional(),
  pathway_next_step: Joi.string().allow(null, '').optional(),
  action_items: Joi.array().items(Joi.string()).allow(null).optional(),
  rationale: Joi.string().allow(null, '').optional()
}).unknown(true);

// --- Unified Output Schema (Flexible) ---
// Note: This validates the INNER response. The wrapper { status, response } is handled manually below.
const unifiedMLOutputSchema = Joi.object({
  user_id: Joi.string().allow(null, '').optional(),
  timestamp: Joi.string().allow(null, '').optional(),
  grade_level: Joi.string().valid('MIDDLE_SCHOOL', 'HIGH_SCHOOL', 'UNDERGRAD', 'UNDERGRADUATE').allow(null, '').optional(),
  common_insights: commonInsightsSchema.allow(null).optional(),
  middle_school_recommendations: middleSchoolBlock.allow(null).optional(),
  high_school_recommendations: highSchoolBlock.allow(null).optional(),
  undergrad_recommendations: undergradBlock.allow(null).optional()
}).unknown(true);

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
 * Validate the ML model's response against the unified output schema.
 *
 * - Automatically detects if the ML returns a wrapper { status: "success", response: { ... } }
 *   and unwraps it safely.
 * - Flexibly autofills missing `user_id`, `timestamp`, and `grade_level` via fallback.
 *
 * @param {object} rawResponse — parsed JSON from ML
 * @param {string} fallbackUid — to inject if missing
 * @param {string} fallbackGradeLevel — to inject if missing
 * @returns {object} validated, unified response data stringifier
 * @throws {MLValidationError} if fundamental validation completely fails
 */
function validateMLOutput(rawResponse, fallbackUid, fallbackGradeLevel) {
  if (!rawResponse || typeof rawResponse !== 'object') {
    logger.error('ML response is not an object', {
      responseType: typeof rawResponse,
      response: String(rawResponse).substring(0, 200)
    });
    throw new MLValidationError('ML service returned invalid response type');
  }

  // 1. Flexible Wrapper Unwrapping
  // Some ML responses are { status: "success", response: { ... } }, others are flat.
  let dataToValidate = rawResponse;
  if (rawResponse.status === 'success' && rawResponse.response && typeof rawResponse.response === 'object') {
    dataToValidate = rawResponse.response;
  }

  // 2. Autofill / Override Core Identity Data
  if (!dataToValidate.user_id) dataToValidate.user_id = fallbackUid;
  if (!dataToValidate.timestamp) dataToValidate.timestamp = new Date().toISOString();
  if (!dataToValidate.grade_level) dataToValidate.grade_level = fallbackGradeLevel;

  // 3. Schema Validation
  const { error, value } = unifiedMLOutputSchema.validate(dataToValidate, {
    abortEarly: false,
    stripUnknown: false
  });

  if (error) {
    const validationErrors = error.details.map(d => ({
      field: d.path.join('.'),
      message: d.message,
      type: d.type
    }));

    logger.error('ML output unified validation failed', {
      grade_level: fallbackGradeLevel,
      errorCount: validationErrors.length,
      errors: validationErrors.slice(0, 5)
    });

    throw new MLValidationError(
      `ML response does not match the unified output schema`,
      validationErrors
    );
  }

  // 4. Verification Check for block population
  const gradeMap = {
    'MIDDLE_SCHOOL': 'middle_school_recommendations',
    'HIGH_SCHOOL': 'high_school_recommendations',
    'UNDERGRAD': 'undergrad_recommendations',
    'UNDERGRADUATE': 'undergrad_recommendations'
  };

  const expectedKey = gradeMap[fallbackGradeLevel];
  if (expectedKey && (!value[expectedKey] || Object.keys(value[expectedKey]).length === 0)) {
    logger.warn(`ML response is missing actual data inside the expected ${expectedKey} block`, {
      expected: expectedKey,
      provided_blocks: Object.keys(value).filter(k => k.includes('recommendations') && value[k])
    });
  }

  logger.info('ML unified output validated successfully', {
    uid: value.user_id,
    grade_level: value.grade_level
  });

  return value;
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
  const activePromises = [];
  let lastError = null;

  logger.info('ML service call starting (Concurrent Overlapping Mode)', {
    uid,
    endpoint,
    tier: tierNumber,
    attempt: 'init'
  });

  for (let attempt = 1; attempt <= ML_MAX_RETRIES + 1; attempt++) {
    const fetchPromise = (async () => {
      logger.info('ML service attempt starting', { uid, attempt, tier: tierNumber });
      
      let response;
      try {
        response = await fetch(endpoint, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'User-Agent': 'The-Path-of-the-Chosen/Backend/2.0'
          },
          body: JSON.stringify(payload)
        });
      } catch (err) {
        if (err.code === 'ECONNREFUSED' || err.code === 'ENOTFOUND' || err.code === 'ETIMEDOUT') {
           throw new MLServiceError(`Network error connecting to ML V${tierNumber}: ${err.message}`, ERROR_CODES.ML_NETWORK_ERROR.code);
        }
        throw new MLServiceError(`Unexpected error calling ML V${tierNumber}: ${err.message}`, ERROR_CODES.ML_SERVICE_ERROR.code);
      }

      if (!response.ok) {
        let errorBody = await response.text().catch(() => '');
        logger.error('ML service HTTP error', { uid, attempt, tier: tierNumber, status: response.status });
        throw new MLServiceError(`ML V${tierNumber} service returned HTTP ${response.status}: ${errorBody.substring(0, 100)}`, ERROR_CODES.ML_SERVICE_ERROR.code);
      }

      let result;
      try {
        result = await response.json();
      } catch (parseErr) {
        throw new MLServiceError('ML service returned invalid JSON response', ERROR_CODES.ML_INVALID_RESPONSE.code);
      }
      return result;
    })();

    activePromises.push(fetchPromise);

    let timeoutId;
    const timeoutPromise = new Promise((_, reject) => {
      timeoutId = setTimeout(() => reject(new Error('GAP_TIMEOUT')), ML_TIMEOUT_MS);
    });

    try {
      const result = await Promise.race([
        Promise.any(activePromises),
        timeoutPromise
      ]);
      
      clearTimeout(timeoutId);
      logger.info('ML service call succeeded', { 
        uid, 
        attempt: 'any', 
        tier: tierNumber, 
        gradeLevel: result.grade_level || result?.response?.grade_level 
      });
      return result;
      
    } catch (err) {
      clearTimeout(timeoutId);
      
      if (err.message === 'GAP_TIMEOUT') {
        logger.warn(`ML service gap timeout reached (${ML_TIMEOUT_MS}ms). Spawning next overlapping request.`, { uid, tier: tierNumber, attempt });
        lastError = new MLTimeoutError();
        continue;
      }
      
      if (err instanceof AggregateError) {
        lastError = err.errors[err.errors.length - 1]; 
        logger.warn('All active concurrent ML service requests failed.', { uid, attempt, tier: tierNumber, error: lastError?.message });
        
        if (attempt <= ML_MAX_RETRIES) {
          const backoffMs = ML_RETRY_DELAY_MS * attempt;
          await new Promise(r => setTimeout(r, backoffMs));
          activePromises.length = 0; 
          continue;
        }
        throw lastError;
      }
      
      throw err;
    }
  }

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
