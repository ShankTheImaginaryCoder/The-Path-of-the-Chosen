const { admin } = require('../config/firebase');
const logger = require('../utils/logger');

/**
 * Firebase ID token verification middleware.
 * Extracts Bearer token from Authorization header, verifies via Firebase Admin,
 * and attaches decoded user info to req.user.
 */
async function verifyToken(req, res, next) {
  try {
    const authHeader = req.headers.authorization || '';
    const match = authHeader.match(/Bearer (.+)/);
    if (!match) {
      logger.warn('Auth: No token provided', { url: req.originalUrl, ip: req.ip });
      return res.status(401).json({ error: 'No token provided' });
    }

    const token = match[1];
    const decoded = await admin.auth().verifyIdToken(token);
    req.user = decoded; // uid, email, etc.
    return next();
  } catch (err) {
    logger.warn('Auth: Token verification failed', {
      url: req.originalUrl,
      ip: req.ip,
      error: err.message
    });
    return res.status(401).json({ error: 'Unauthorized' });
  }
}

module.exports = verifyToken;
