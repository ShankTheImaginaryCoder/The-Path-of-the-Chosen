const router = require('express').Router();
const authMiddleware = require('../middleware/authMiddleware');
const tierValidators = require('../middleware/tierValidators');
const assessmentController = require('../controllers/assessmentController');
const { recLimiter } = require('../middleware/rateLimiter');

/**
 * Assessment Tier Routes
 * These endpoints handle multi-tiered career assessments.
 * 
 * Flow:
 * 1. User completes Tier 1 → POST /assessments/tier/1
 * 2. User completes Tier 2 → POST /assessments/tier/2  (requires Tier 1)
 * 3. User completes Tier 3 → POST /assessments/tier/3  (requires Tier 1 + 2)
 * 
 * GET /assessments/recommendations → Retrieve latest results
 */

// ========================
// POST: Submit Tier Assessments
// ========================

/**
 * POST /assessments/tier/1
 * Submit Tier 1 assessment (foundational questions)
 * 
 * Request body:
 * {
 *   "grade_level": "HIGH_SCHOOL",
 *   "tier_1_data": { ... user answers ... }
 * }
 */
router.post(
  '/tier/1',
  authMiddleware,
  recLimiter,
  tierValidators.validateTier1,
  assessmentController.submitTier1
);

/**
 * POST /assessments/tier/2
 * Submit Tier 2 assessment (advanced questions, requires Tier 1 complete)
 * 
 * Request body:
 * {
 *   "grade_level": "HIGH_SCHOOL",
 *   "tier_1_data": { ... auto-fetched from DB ... },
 *   "tier_2_data": { ... user answers ... }
 * }
 */
router.post(
  '/tier/2',
  authMiddleware,
  recLimiter,
  tierValidators.validateTier2,
  assessmentController.submitTier2
);

/**
 * POST /assessments/tier/3
 * Submit Tier 3 assessment (clarifications & refinement)
 * Requires both Tier 1 and Tier 2 to be completed
 * 
 * Request body:
 * {
 *   "grade_level": "HIGH_SCHOOL",
 *   "tier_1_data": { ... auto-fetched ... },
 *   "tier_2_data": { ... auto-fetched ... },
 *   "tier_3_data": { ... user clarifications ... }
 * }
 */
router.post(
  '/tier/3',
  authMiddleware,
  recLimiter,
  tierValidators.validateTier3,
  assessmentController.submitTier3
);

// ========================
// GET: Retrieve Recommendations
// ========================

/**
 * GET /assessments/recommendations
 * Retrieve the latest recommendations from any completed tier assessment.
 * Returns the most recent successful ML service response.
 */
router.get(
  '/recommendations',
  authMiddleware,
  assessmentController.getLatestRecommendations
);

module.exports = router;
