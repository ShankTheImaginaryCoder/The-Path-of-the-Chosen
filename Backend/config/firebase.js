const admin = require('firebase-admin');
const logger = require('../utils/logger');

// ========================
// Firebase Admin Initialization
// ========================
// Supports two methods:
// 1. GOOGLE_APPLICATION_CREDENTIALS_JSON env var (for hosting platforms like Render)
// 2. Local serviceAccountKey.json file (for local development)

let serviceAccount;

if (process.env.GOOGLE_APPLICATION_CREDENTIALS_JSON) {
  // Method 1: Parse from environment variable (used on Render / production)
  try {
    serviceAccount = JSON.parse(process.env.GOOGLE_APPLICATION_CREDENTIALS_JSON);
    logger.info('Firebase: Using credentials from environment variable');
  } catch (err) {
    logger.error('Firebase: Failed to parse GOOGLE_APPLICATION_CREDENTIALS_JSON', {
      error: err.message
    });
    throw new Error('Invalid GOOGLE_APPLICATION_CREDENTIALS_JSON environment variable');
  }
} else {
  // Method 2: Load from local file (used in local development)
  try {
    serviceAccount = require('./serviceAccountKey.json');
    logger.info('Firebase: Using credentials from serviceAccountKey.json');
  } catch (err) {
    logger.error('Firebase: serviceAccountKey.json not found and no env var set', {
      error: err.message
    });
    throw new Error(
      'Firebase credentials not found. Either set GOOGLE_APPLICATION_CREDENTIALS_JSON env var ' +
      'or place serviceAccountKey.json in config/ directory.'
    );
  }
}

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();
module.exports = { admin, db };
