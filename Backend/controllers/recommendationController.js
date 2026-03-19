const recommendationService = require('../services/recommendationService');
const cacheService = require('../services/cacheService');
const logger = require('../utils/logger');
const { db } = require('../config/firebase');

/**
 * Helper to coerce input to a string array.
 */
function asArray(x) {
  if (!x) return [];
  return Array.isArray(x) ? x : [String(x)];
}

/**
 * POST /api/recommend — Generate career recommendations from posted input.
 * Input: { skills[], interests[], education, preferences[] }
 */
async function recommend(req, res, next) {
  try {
    const start = Date.now();
    const uid = req.user.uid;

    const input = {
      skills: asArray(req.body.skills),
      interests: asArray(req.body.interests),
      education: req.body.education || '',
      preferences: asArray(req.body.preferences)
    };

    // Check in-memory cache
    const cacheKey = cacheService.generateKey(`rec:${uid}`, input);
    const cached = cacheService.get(cacheKey);
    if (cached) {
      logger.info('Recommendation cache hit', { uid, latencyMs: Date.now() - start });
      return res.json({ source: 'cache', recommendations: cached.recommendations });
    }

    // Generate fresh recommendations via service
    const { recommendations, explanations } = await recommendationService.generateRecommendations(input);

    // Cache in-memory
    cacheService.set(cacheKey, { recommendations, explanations });

    // Persist to Firestore for insights API
    await recommendationService.storeResults(uid, recommendations, explanations);

    const latency = Date.now() - start;
    logger.info('Recommendation generated', { uid, latencyMs: latency, count: recommendations.length });

    return res.json({ source: 'computed', recommendations });
  } catch (err) {
    logger.error('recommend error', { error: err.message });
    next(err);
  }
}

/**
 * GET /api/recommendations — Existing endpoint used by Flutter.
 * Returns cached or freshly-computed results using stored user preferences.
 * Maintained for backward compatibility with the Flutter frontend.
 */
async function generateRecommendation(req, res, next) {
  try {
    const start = Date.now();
    const uid = req.user.uid;
    const REC_TTL = process.env.REC_TTL_SECONDS ? parseInt(process.env.REC_TTL_SECONDS) : 86400;

    // Check Firestore cache first (existing logic for Flutter compat)
    const cachedRef = db.collection('users').doc(uid).collection('recommendations').doc('latest');
    const cachedSnap = await cachedRef.get();

    if (cachedSnap.exists) {
      const cached = cachedSnap.data();
      const createdAt = cached.createdAt;
      let ts = 0;
      if (createdAt && createdAt.seconds) ts = createdAt.seconds;
      else if (createdAt) ts = Math.floor(new Date(createdAt).getTime() / 1000);

      const nowSec = Math.floor(Date.now() / 1000);
      if ((nowSec - ts) <= REC_TTL && Array.isArray(cached.results) && cached.results.length) {
        logger.info('Recommendation Firestore cache hit', { uid, latencyMs: Date.now() - start });
        return res.json({ source: 'cache', results: cached.results });
      }
    }

    // Fetch user preferences
    const prefSnap = await db.collection('users').doc(uid).collection('preferences').doc('main').get();
    const prefs = prefSnap.exists ? prefSnap.data() : {};

    const input = {
      skills: asArray(prefs.skills),
      interests: asArray(prefs.interests),
      education: prefs.education || '',
      preferences: asArray(prefs.preferences)
    };

    // Generate via service
    const { recommendations, explanations } = await recommendationService.generateRecommendations(input);

    // Map to legacy response shape: { id, title, field, score }
    const results = recommendations;

    // Store in Firestore
    await cachedRef.set({ results, explanations, createdAt: new Date() });

    const latency = Date.now() - start;
    logger.info('Recommendation computed (legacy)', { uid, latencyMs: latency, count: results.length });

    return res.json({ source: 'computed', results });
  } catch (err) {
    logger.error('generateRecommendation error', { error: err.message });
    next(err);
  }
}

module.exports = { recommend, generateRecommendation };
