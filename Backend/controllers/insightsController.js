const recommendationService = require('../services/recommendationService');
const logger = require('../utils/logger');

/**
 * GET /api/insights — Return reasoning behind the user's latest recommendations.
 */
async function getInsights(req, res, next) {
  try {
    const uid = req.user.uid;
    const explanations = await recommendationService.getStoredExplanations(uid);

    if (!explanations || explanations.length === 0) {
      return res.json({
        message: 'No recommendations found. Please generate recommendations first.',
        insights: []
      });
    }

    // Map to response format
    const insights = explanations.map(e => ({
      career: e.career,
      reason: e.reason,
      matchedSkills: e.matchedSkills || [],
      matchedInterests: e.matchedInterests || []
    }));

    logger.info('Insights fetched', { uid, count: insights.length });
    return res.json({ insights });
  } catch (err) {
    logger.error('getInsights error', { error: err.message });
    next(err);
  }
}

module.exports = { getInsights };
