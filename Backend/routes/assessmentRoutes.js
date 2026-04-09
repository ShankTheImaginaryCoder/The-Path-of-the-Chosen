const router = require('express').Router();
const authMiddleware = require('../middleware/authMiddleware');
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
 * 
 * NOTE: No input validation — raw body is forwarded to ML model.
 *       Output validation happens AFTER ML responds (in assessmentController).
 */

// ========================
// POST: Submit Tier Assessments (no input validation)
// ========================

router.post(
  '/tier/1',
  authMiddleware,
  recLimiter,
  assessmentController.submitTier1
);

router.post(
  '/tier/2',
  authMiddleware,
  recLimiter,
  assessmentController.submitTier2
);

router.post(
  '/tier/3',
  authMiddleware,
  recLimiter,
  assessmentController.submitTier3
);

// ========================
// GET: Retrieve Recommendations
// ========================

router.get(
  '/recommendations',
  authMiddleware,
  assessmentController.getLatestRecommendations
);

module.exports = router;
