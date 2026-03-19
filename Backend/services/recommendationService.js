const { db } = require('../config/firebase');
const logger = require('../utils/logger');

/**
 * Normalize an input to a lowercase-trimmed string array.
 */
function asArray(x) {
  if (!x) return [];
  return (Array.isArray(x) ? x : [String(x)])
    .map(s => String(s).trim().toLowerCase())
    .filter(Boolean);
}

/**
 * Rule-based scoring for career recommendations.
 *
 * Scoring weights:
 *   skill match  → +2
 *   interest     → +1
 *   education    → +1.5
 *   preference   → +0.5
 *
 * Architecture note: This function is designed to be replaced by an ML model
 * in the future. Keep the same input/output contract.
 *
 * @param {{ skills: string[], interests: string[], education: string, preferences: string[] }} input
 * @returns {Promise<{ recommendations: object[], explanations: object[] }>}
 */
async function generateRecommendations(input) {
  const userSkills = asArray(input.skills);
  const userInterests = asArray(input.interests);
  const userEducation = (input.education || '').toLowerCase().trim();
  const userPreferences = asArray(input.preferences);

  // Fetch careers from Firestore — select only needed fields
  const careersSnap = await db.collection('careers')
    .select('title', 'field', 'skillsRequired', 'interests', 'educationLevel', 'tags')
    .get();

  const scored = [];
  const explanations = [];

  careersSnap.forEach(doc => {
    const c = doc.data() || {};
    const careerSkills = asArray(c.skillsRequired);
    const careerInterests = asArray(c.interests);
    const careerEducation = (c.educationLevel || '').toLowerCase().trim();
    const careerTags = asArray(c.tags);

    let score = 0;
    const reasons = [];

    // Skill matching (+2 each)
    const matchedSkills = [];
    careerSkills.forEach(skill => {
      if (userSkills.includes(skill)) {
        score += 2;
        matchedSkills.push(skill);
      }
    });
    if (matchedSkills.length > 0) {
      reasons.push(`Strong match with ${matchedSkills.join(', ')} skills`);
    }

    // Interest matching (+1 each)
    const matchedInterests = [];
    careerInterests.forEach(interest => {
      if (userInterests.includes(interest)) {
        score += 1;
        matchedInterests.push(interest);
      }
    });
    if (matchedInterests.length > 0) {
      reasons.push(`Aligned interests: ${matchedInterests.join(', ')}`);
    }

    // Education matching (+1.5)
    if (userEducation && careerEducation && userEducation.includes(careerEducation)) {
      score += 1.5;
      reasons.push(`Education level matches: ${careerEducation}`);
    }

    // Preference / tag matching (+0.5 each)
    const matchedPrefs = [];
    careerTags.forEach(tag => {
      if (userPreferences.includes(tag)) {
        score += 0.5;
        matchedPrefs.push(tag);
      }
    });
    if (matchedPrefs.length > 0) {
      reasons.push(`Preference match: ${matchedPrefs.join(', ')}`);
    }

    if (score > 0) {
      scored.push({
        id: doc.id,
        title: c.title || 'Unknown',
        field: c.field || '',
        rawScore: score
      });
      explanations.push({
        id: doc.id,
        career: c.title || 'Unknown',
        reason: reasons.join('. ') || 'General match based on profile',
        matchedSkills,
        matchedInterests
      });
    }
  });

  // Sort by raw score descending
  scored.sort((a, b) => b.rawScore - a.rawScore);

  // Normalize scores to 0–1 range
  const maxScore = scored.length > 0 ? scored[0].rawScore : 1;
  const recommendations = scored.slice(0, 10).map(item => ({
    id: item.id,
    title: item.title,
    field: item.field,
    score: parseFloat((item.rawScore / maxScore).toFixed(2))
  }));

  // Filter explanations to top-10 only
  const topIds = new Set(recommendations.map(r => r.id));
  const topExplanations = explanations.filter(e => topIds.has(e.id));

  logger.info('Recommendations generated', {
    inputSkills: userSkills.length,
    inputInterests: userInterests.length,
    careersScanned: careersSnap.size,
    resultsReturned: recommendations.length
  });

  return { recommendations, explanations: topExplanations };
}

/**
 * Fetch stored explanations for a user's latest recommendations.
 */
async function getStoredExplanations(uid) {
  const snap = await db.collection('users').doc(uid)
    .collection('recommendations').doc('latest').get();

  if (!snap.exists) return [];
  const data = snap.data();
  return data.explanations || [];
}

/**
 * Store recommendation results + explanations in Firestore for the user.
 */
async function storeResults(uid, recommendations, explanations) {
  await db.collection('users').doc(uid)
    .collection('recommendations').doc('latest')
    .set({
      results: recommendations,
      explanations,
      createdAt: new Date()
    });
}

module.exports = { generateRecommendations, getStoredExplanations, storeResults };
