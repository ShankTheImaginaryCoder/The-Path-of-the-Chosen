const { ERROR_CODES, createErrorResponse } = require('../constants/errorCodes');

/**
 * Formats successful recommendation response to a consistent structure.
 * 
 * @param {object} mlResponse - Response from ML service
 * @param {string} uid - User ID
 * @returns {object} Formatted success response
 */
function formatSuccessResponse(mlResponse, uid) {
  return {
    success: true,
    data: {
      user_id: uid,
      timestamp: mlResponse.timestamp || new Date().toISOString(),
      grade_level: mlResponse.grade_level,
      common_insights: mlResponse.common_insights,
      // Include only the relevant recommendations for the grade level
      recommendations: {
        middle_school: mlResponse.middle_school_recommendations || null,
        high_school: mlResponse.high_school_recommendations || null,
        undergrad: mlResponse.undergrad_recommendations || null
      }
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
    success: true,
    data: {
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
 * Called when ML service is down or unreachable.
 * 
 * @param {string} detailedReason - Reason for failure (timeout, connection error, etc.)
 * @returns {object} Formatted error response
 */
function formatMLUnavailableResponse(detailedReason = null) {
  return formatErrorResponse(ERROR_CODES.ML_SERVICE_UNAVAILABLE, 
    detailedReason ? { reason: detailedReason } : null);
}

/**
 * Formats ML response validation error.
 * Called when ML returns data that doesn't match expected schema.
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
 * Called when user tries to submit tier 2/3 without completing previous tiers.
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
