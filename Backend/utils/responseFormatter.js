const { ERROR_CODES, createErrorResponse } = require('../constants/errorCodes');

/**
 * Formats successful recommendation response.
 * 
 * Output shape matches what Flutter expects:
 * { status: "success", response: { user_id, timestamp, grade_level, common_insights, *_recommendations } }
 * 
 * The mlResponse has already been unwrapped/validated by mlAdapter.validateMLOutput(),
 * so it always contains the inner data regardless of which tier produced it.
 *
 * @param {object} mlResponse - Validated (and unwrapped) response from ML service
 * @param {string} uid - User ID
 * @returns {object} Formatted success response for Flutter
 */
function formatSuccessResponse(mlResponse, uid) {
  return {
    status: 'success',
    response: {
      user_id: mlResponse.user_id || uid,
      timestamp: mlResponse.timestamp || new Date().toISOString(),
      grade_level: mlResponse.grade_level,
      common_insights: mlResponse.common_insights,
      middle_school_recommendations: mlResponse.middle_school_recommendations || null,
      high_school_recommendations: mlResponse.high_school_recommendations || null,
      undergrad_recommendations: mlResponse.undergrad_recommendations || null
    }
  };
}

/**
 * Formats error response with consistent structure.
 * 
 * @param {object} errorDef - Error code definition from ERROR_CODES
 * @param {string|object} details - Optional details
 * @returns {object} Formatted error response
 */
function formatErrorResponse(errorDef, details = null) {
  return createErrorResponse(errorDef, details);
}

/**
 * Formats tier assessment submission response.
 * 
 * @param {number} tierNumber - Which tier was submitted (1, 2, or 3)
 * @param {string} uid - User ID
 * @param {object} savedData - Data that was saved
 * @returns {object} Formatted response
 */
function formatTierSubmissionResponse(tierNumber, uid, savedData) {
  return {
    status: 'success',
    response: {
      tier_number: tierNumber,
      user_id: uid,
      saved_at: new Date().toISOString(),
      message: `Tier ${tierNumber} assessment submitted successfully`,
      savedData
    }
  };
}

/**
 * Formats ML service unavailability error response.
 * 
 * @param {string} detailedReason - Reason for failure
 * @returns {object} Formatted error response
 */
function formatMLUnavailableResponse(detailedReason = null) {
  return formatErrorResponse(ERROR_CODES.ML_SERVICE_UNAVAILABLE, 
    detailedReason ? { reason: detailedReason } : null);
}

/**
 * Formats ML response validation error.
 * 
 * @param {string[]} validationErrors - Array of validation error messages
 * @returns {object} Formatted error response
 */
function formatMLValidationErrorResponse(validationErrors) {
  return formatErrorResponse(ERROR_CODES.ML_INVALID_RESPONSE, {
    validation_errors: validationErrors
  });
}

/**
 * Formats tier prerequisite error.
 * 
 * @param {number} attemptedTier - Which tier user tried to submit
 * @param {number} requiredTier - Which tier must be completed first
 * @returns {object} Formatted error response
 */
function formatTierPrerequisiteError(attemptedTier, requiredTier) {
  const errorCode = requiredTier === 1 ? ERROR_CODES.TIER_1_NOT_COMPLETED :
                    requiredTier === 2 ? ERROR_CODES.TIER_2_NOT_COMPLETED :
                    ERROR_CODES.TIER_PREREQUISITE_NOT_MET;
  
  return formatErrorResponse(errorCode, {
    attempted_tier: attemptedTier,
    required_tier: requiredTier
  });
}

module.exports = {
  formatSuccessResponse,
  formatErrorResponse,
  formatTierSubmissionResponse,
  formatMLUnavailableResponse,
  formatMLValidationErrorResponse,
  formatTierPrerequisiteError
};
