const { db } = require('../config/firebase');
const tierService = require('../services/tierService');
const mlAdapter = require('../services/mlAdapter');
const logger = require('../utils/logger');
const responseFormatter = require('../utils/responseFormatter');
const { ERROR_CODES, createErrorResponse } = require('../constants/errorCodes');

/**
 * Submit a tier assessment (1, 2, or 3) to generate career recommendations.
 * 
 * This is the main orchestration endpoint that:
 * 1. Validates the tier number
 * 2. Checks tier prerequisites
 * 3. Retrieves the user's grade level
 * 4. Composes the final ML payload
 * 5. Calls the ML service
 * 6. Validates the ML response
 * 7. Saves results to Firestore
 * 8. Returns structured response to frontend
 * 
 * @param {number} tierNumber - The tier being submitted (1, 2, or 3)
 * @param {object} req - Express request
 * @param {object} res - Express response
 * @param {function} next - Express error handler
 */
async function submitTierAssessment(tierNumber, req, res, next) {
  const uid = req.user.uid;
  const validatedBody = req.validatedBody;
  const startTime = Date.now();

  try {
    // ====== STEP 1: Validate tier number ======
    if (![1, 2, 3].includes(tierNumber)) {
      logger.warn('Invalid tier number', { uid, tierNumber });
      const response = createErrorResponse(ERROR_CODES.INVALID_TIER);
      return res.status(400).json(response);
    }

    logger.info('Tier assessment submission started', {
      uid,
      tier: tierNumber,
      gradeLevel: validatedBody.grade_level
    });

    // ====== STEP 2: Check prerequisites ======
    if (tierNumber > 1) {
      const storedTiers = await tierService.getTierData(uid);
      
      if (tierNumber === 2 && !storedTiers.tier_1_data) {
        logger.warn('Tier 2 submitted without Tier 1 prerequisite', { uid });
        const response = responseFormatter.formatTierPrerequisiteError(2, 1);
        return res.status(400).json(response);
      }
      
      if (tierNumber === 3 && (!storedTiers.tier_1_data || !storedTiers.tier_2_data)) {
        logger.warn('Tier 3 submitted without Tier 1/2 prerequisites', { uid });
        const missingTier = !storedTiers.tier_1_data ? 1 : 2;
        const response = responseFormatter.formatTierPrerequisiteError(3, missingTier);
        return res.status(400).json(response);
      }
    }

    // ====== STEP 3: Get user's grade level ======
    // Grade level comes from request; verify it's consistent across tiers
    const gradeLevel = validatedBody.grade_level;

    // ====== STEP 4: Compose final ML payload ======
    logger.info('Composing ML payload', { uid, tier: tierNumber });
    
    const composedData = await tierService.composeFinalPayload(
      uid,
      tierNumber,
      validatedBody[`tier_${tierNumber}_data`] || validatedBody.tier_data
    );

    const mlPayload = mlAdapter.buildMLPayload(
      uid,
      gradeLevel,
      tierNumber,
      composedData
    );

    logger.info('ML payload ready', {
      uid,
      tier: tierNumber,
      payloadSize: JSON.stringify(mlPayload).length
    });

    // ====== STEP 5: Call ML service ======
    let mlResponse;
    try {
      logger.info('Calling ML service', { uid, tier: tierNumber, endpoint: '/api/v3/recommend' });
      mlResponse = await mlAdapter.callML(mlPayload, uid);
    } catch (mlError) {
      if (mlError instanceof mlAdapter.MLTimeoutError) {
        logger.error('ML service timeout', { uid, tier: tierNumber });
        const response = responseFormatter.formatMLUnavailableResponse('Service timeout');
        return res.status(504).json(response);
      }

      if (mlError instanceof mlAdapter.MLValidationError) {
        logger.error('ML validation error', {
          uid,
          tier: tierNumber,
          errors: mlError.validationErrors.slice(0, 3)
        });
        const response = responseFormatter.formatMLValidationErrorResponse(
          mlError.validationErrors.map(e => e.message)
        );
        return res.status(502).json(response);
      }

      if (mlError instanceof mlAdapter.MLServiceError) {
        logger.error('ML service error', { uid, tier: tierNumber, error: mlError.message });
        const response = responseFormatter.formatMLUnavailableResponse(mlError.message);
        return res.status(mlError.status || 502).json(response);
      }

      // Unknown error
      throw mlError;
    }

    // ====== STEP 6: Validate ML response ======
    logger.info('Validating ML response', { uid, tier: tierNumber });
    
    let validatedResponse;
    try {
      validatedResponse = mlAdapter.validateMLResponse(mlResponse, gradeLevel);
    } catch (validationErr) {
      if (validationErr instanceof mlAdapter.MLValidationError) {
        logger.error('ML response validation failed', {
          uid,
          tier: tierNumber,
          errors: validationErr.validationErrors.slice(0, 3)
        });
        const response = responseFormatter.formatMLValidationErrorResponse(
          validationErr.validationErrors.map(e => e.message)
        );
        return res.status(502).json(response);
      }
      throw validationErr;
    }

    // ====== STEP 7: Save tier data to Firestore ======
    logger.info('Saving tier data', { uid, tier: tierNumber });
    
    try {
      await tierService.saveTierData(
        uid,
        tierNumber,
        validatedBody[`tier_${tierNumber}_data`] || validatedBody.tier_data
      );
    } catch (saveErr) {
      logger.error('Failed to save tier data', {
        uid,
        tier: tierNumber,
        error: saveErr.message
      });
      const response = createErrorResponse(ERROR_CODES.DATA_PERSISTENCE_FAILED);
      return res.status(500).json(response);
    }

    // ====== STEP 8: Save ML recommendations to Firestore ======
    logger.info('Saving ML recommendations', { uid, tier: tierNumber });
    
    try {
      const recommendationsRef = db.collection('users').doc(uid)
        .collection('recommendations').doc(`tier_${tierNumber}`);
      
      await recommendationsRef.set({
        tier: tierNumber,
        mlResponse: validatedResponse,
        createdAt: new Date(),
        updatedAt: new Date()
      }, { merge: true });

      // Also update the latest recommendations doc
      const latestRef = db.collection('users').doc(uid)
        .collection('recommendations').doc('latest');
      
      await latestRef.set({
        tier: tierNumber,
        mlResponse: validatedResponse,
        createdAt: new Date(),
        updatedAt: new Date()
      }, { merge: true });

    } catch (saveErr) {
      logger.error('Failed to save recommendations', {
        uid,
        tier: tierNumber,
        error: saveErr.message
      });
      // Log the error but don't fail — the tier data was saved
    }

    // ====== STEP 9: Return success response ======
    const latency = Date.now() - startTime;
    logger.info('Tier assessment completed successfully', {
      uid,
      tier: tierNumber,
      latencyMs: latency
    });

    const successResponse = responseFormatter.formatSuccessResponse(validatedResponse, uid);
    return res.status(200).json(successResponse);

  } catch (error) {
    logger.error('Unexpected error in submitTierAssessment', {
      uid,
      tier: tierNumber,
      error: error.message,
      stack: error.stack
    });
    next(error);
  }
}

/**
 * Handle POST /api/assessments/tier/1
 */
async function submitTier1(req, res, next) {
  return submitTierAssessment(1, req, res, next);
}

/**
 * Handle POST /api/assessments/tier/2
 */
async function submitTier2(req, res, next) {
  return submitTierAssessment(2, req, res, next);
}

/**
 * Handle POST /api/assessments/tier/3
 */
async function submitTier3(req, res, next) {
  return submitTierAssessment(3, req, res, next);
}

/**
 * Get the latest recommendations for the current user.
 * Returns the most recent successful tier assessment result.
 * 
 * @param {object} req - Express request
 * @param {object} res - Express response
 * @param {function} next - Express error handler
 */
async function getLatestRecommendations(req, res, next) {
  const uid = req.user.uid;

  try {
    logger.info('Fetching latest recommendations', { uid });

    const docRef = db.collection('users').doc(uid)
      .collection('recommendations').doc('latest');
    
    const docSnap = await docRef.get();

    if (!docSnap.exists) {
      logger.info('No recommendations found', { uid });
      const response = createErrorResponse(
        { ...ERROR_CODES.ML_SERVICE_ERROR, code: 'NO_RECOMMENDATIONS_FOUND', message: 'No assessment results found' }
      );
      return res.status(404).json(response);
    }

    const data = docSnap.data();
    const response = responseFormatter.formatSuccessResponse(data.mlResponse, uid);
    return res.status(200).json(response);

  } catch (error) {
    logger.error('Error fetching recommendations', { uid, error: error.message });
    next(error);
  }
}

module.exports = {
  submitTier1,
  submitTier2,
  submitTier3,
  getLatestRecommendations,
  // Export for testing/debugging
  submitTierAssessment
};
