const express = require('express');
const verifyToken = require('../middleware/authMiddleware');
const { body, validationResult } = require('express-validator');
const { createUser, getUser, updateUser } = require('../controllers/userController');
const { savePreferences, getPreferences } = require('../controllers/preferenceController');
const { recommend, generateRecommendation } = require('../controllers/recommendationController');
const { createProfile, getProfile, updateProfile } = require('../controllers/profileController');
const { getInsights } = require('../controllers/insightsController');
const { recLimiter } = require('../middleware/rateLimiter');
const { validateProfile, validateId } = require('../middleware/validators');
const { validateMLInputSchema } = require('../middleware/schemaValidator');
const authRoutes = require('./authRoutes');
const assessmentRoutes = require('./assessmentRoutes');

const router = express.Router();

// ========================
// Auth Routes
// ========================
router.use('/auth', authRoutes);

// ========================
// Assessment Routes (NEW - Tiered ML Pipeline)
// ========================
// Handles tier 1/2/3 submissions and retrieving recommendations
router.use('/assessments', assessmentRoutes);

// ========================
// User Routes (legacy — kept for backward compatibility)
// ========================
router.post('/create-user', verifyToken, createUser);
router.get('/user', verifyToken, getUser);
router.put('/user', verifyToken, updateUser);

// ========================
// Profile Routes (new)
// ========================
router.post('/profile', verifyToken, validateProfile, createProfile);
router.get('/profile/:id', verifyToken, validateId, getProfile);
router.put('/profile/:id', verifyToken, validateId, validateProfile, updateProfile);

// ========================
// Preferences
// ========================
router.post(
  '/preferences',
  verifyToken,
  [
    body('skills').optional().isArray(),
    body('interests').optional().isArray()
  ],
  (req, res, next) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });
    next();
  },
  savePreferences
);
router.get('/preferences', verifyToken, getPreferences);

// ========================
// Recommendations (Legacy)
// ========================
// New POST endpoint — accepts body input
router.post('/recommend', verifyToken, recLimiter, validateMLInputSchema, recommend);

// Legacy GET endpoint — used by Flutter frontend (uses stored preferences)
router.get('/recommendations', verifyToken, recLimiter, generateRecommendation);

// ========================
// Insights / Explanation API
// ========================
router.get('/insights', verifyToken, getInsights);

module.exports = router;
