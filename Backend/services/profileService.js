const { db } = require('../config/firebase');
const logger = require('../utils/logger');

/**
 * Create a user profile if it does not already exist.
 */
async function createProfile(uid, email, data = {}) {
  const userRef = db.collection('users').doc(uid);
  const doc = await userRef.get();

  if (doc.exists) {
    logger.info('Profile already exists', { uid });
    return doc.data();
  }

  const profile = {
    uid,
    email: email || '',
    name: data.name || '',
    education: data.education || '',
    createdAt: new Date(),
    updatedAt: new Date()
  };

  await userRef.set(profile);
  logger.info('Profile created', { uid });
  return profile;
}

/**
 * Fetch a user profile by uid.
 */
async function getProfile(uid) {
  const doc = await db.collection('users').doc(uid).get();
  if (!doc.exists) return null;
  return doc.data();
}

/**
 * Update an existing user profile (merge).
 */
async function updateProfile(uid, data) {
  const allowedFields = ['name', 'education'];
  const updates = {};

  for (const field of allowedFields) {
    if (data[field] !== undefined) {
      updates[field] = data[field];
    }
  }

  updates.updatedAt = new Date();

  await db.collection('users').doc(uid).update(updates);
  logger.info('Profile updated', { uid, fields: Object.keys(updates) });
  return updates;
}

module.exports = { createProfile, getProfile, updateProfile };
