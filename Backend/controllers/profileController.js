const profileService = require('../services/profileService');
const logger = require('../utils/logger');

/**
 * POST /api/profile — Create user profile
 */
async function createProfile(req, res, next) {
  try {
    const uid = req.user.uid;
    const email = req.user.email || '';
    const profile = await profileService.createProfile(uid, email, req.body);
    return res.status(201).json({ success: true, data: profile });
  } catch (err) {
    logger.error('createProfile error', { error: err.message });
    next(err);
  }
}

/**
 * GET /api/profile/:id — Fetch profile by ID
 */
async function getProfile(req, res, next) {
  try {
    const uid = req.params.id;
    const profile = await profileService.getProfile(uid);
    if (!profile) {
      return res.status(404).json({ error: 'Profile not found' });
    }
    return res.json({ success: true, data: profile });
  } catch (err) {
    logger.error('getProfile error', { error: err.message });
    next(err);
  }
}

/**
 * PUT /api/profile/:id — Update profile
 */
async function updateProfile(req, res, next) {
  try {
    const uid = req.params.id;
    const updates = await profileService.updateProfile(uid, req.body);
    return res.json({ success: true, message: 'Profile updated', data: updates });
  } catch (err) {
    logger.error('updateProfile error', { error: err.message });
    next(err);
  }
}

module.exports = { createProfile, getProfile, updateProfile };
