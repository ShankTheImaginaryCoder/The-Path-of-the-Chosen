const express = require('express');
const verifyToken = require('../middleware/authMiddleware');
const { createUser, getUser, updateUser } = require('../controllers/userController');
const { createProfile, getProfile, updateProfile } = require('../controllers/profileController');
const { validateProfile, validateId } = require('../middleware/validators');
const authRoutes = require('./authRoutes');
const assessmentRoutes = require('./assessmentRoutes');

const router = express.Router();

// ========================
// Auth Routes
// ========================
router.use('/auth', authRoutes);

// ========================
// Assessment Routes (Tiered ML Pipeline)
// Handles tier 1/2/3 submissions and retrieving recommendations.
// All recommendations come from the hosted ML model:
//   Tier 1 → POST https://the-path-of-the-chosen.vercel.app/api/v1/recommend
//   Tier 2 → POST https://the-path-of-the-chosen.vercel.app/api/v2/recommend
//   Tier 3 → POST https://the-path-of-the-chosen.vercel.app/api/v3/recommend
// ========================
router.use('/assessments', assessmentRoutes);

// ========================
// User Routes
// ========================
router.post('/create-user', verifyToken, createUser);
router.get('/user', verifyToken, getUser);
router.put('/user', verifyToken, updateUser);

// ========================
// Profile Routes
// ========================
router.post('/profile', verifyToken, validateProfile, createProfile);
router.get('/profile/:id', verifyToken, validateId, getProfile);
router.put('/profile/:id', verifyToken, validateId, validateProfile, updateProfile);

module.exports = router;
