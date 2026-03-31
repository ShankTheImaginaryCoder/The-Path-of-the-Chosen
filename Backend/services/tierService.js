const { db } = require('../config/firebase');
const logger = require('../utils/logger');

// ========================
// Firestore collection path helpers
// ========================

function tierRef(uid) {
  return db.collection('users').doc(uid).collection('tier_data');
}

// ========================
// Persist a single tier's data
// ========================

/**
 * Save (upsert) tier data for a user.
 * @param {string} uid
 * @param {1|2|3} tierNumber
 * @param {object} data — validated tier payload
 */
async function saveTierData(uid, tierNumber, data) {
  const docId = `tier_${tierNumber}`;
  await tierRef(uid).doc(docId).set(
    { ...data, updatedAt: new Date() },
    { merge: true }
  );
  logger.info('Tier data saved', { uid, tier: tierNumber });
}

// ========================
// Load all stored tiers for a user
// ========================

/**
 * Retrieve all stored tier data for a user.
 * @param {string} uid
 * @returns {{ tier_1_data: object|null, tier_2_data: object|null, tier_3_data: object|null }}
 */
async function getTierData(uid) {
  const result = { tier_1_data: null, tier_2_data: null, tier_3_data: null };

  const snap = await tierRef(uid).get();
  snap.forEach(doc => {
    const key = doc.id; // 'tier_1', 'tier_2', 'tier_3'
    const mapped = `${key}_data`;   // 'tier_1_data', etc.
    if (result.hasOwnProperty(mapped)) {
      const d = { ...doc.data() };
      delete d.updatedAt; // strip internal field
      result[mapped] = d;
    }
  });

  return result;
}

// ========================
// Compose the final ML payload from stored + incoming data
// ========================

/**
 * Compose the complete tiered payload for the ML model.
 *
 * Rules:
 *  - Tier 1: uses incoming data directly
 *  - Tier 2: stored tier_1 + incoming tier_2 data
 *  - Tier 3: stored tier_1 + stored tier_2 + incoming clarifications
 *
 * @param {string} uid
 * @param {1|2|3} currentTier — the tier being submitted now
 * @param {object} incomingData — the validated request body's tier-specific data
 * @returns {{ tier_1_data, tier_2_data, tier_3_data }} — composed payload
 * @throws {Error} if prerequisite tiers are missing
 */
async function composeFinalPayload(uid, currentTier, incomingData) {
  const stored = await getTierData(uid);
  const payload = { tier_1_data: null, tier_2_data: null, tier_3_data: null };

  if (currentTier === 1) {
    // Tier 1 is self-contained
    payload.tier_1_data = incomingData;

  } else if (currentTier === 2) {
    // Tier 2 requires stored tier 1
    if (!stored.tier_1_data) {
      const err = new Error('Tier 1 data must be completed before submitting Tier 2');
      err.status = 400;
      throw err;
    }
    payload.tier_1_data = stored.tier_1_data;
    payload.tier_2_data = { ...stored.tier_1_data, ...incomingData };

  } else if (currentTier === 3) {
    // Tier 3 requires stored tier 1 AND tier 2
    if (!stored.tier_1_data) {
      const err = new Error('Tier 1 data must be completed before submitting Tier 3');
      err.status = 400;
      throw err;
    }
    if (!stored.tier_2_data) {
      const err = new Error('Tier 2 data must be completed before submitting Tier 3');
      err.status = 400;
      throw err;
    }
    payload.tier_1_data = stored.tier_1_data;
    payload.tier_2_data = stored.tier_2_data;
    payload.tier_3_data = {
      ...stored.tier_2_data,
      clarifications: incomingData.clarifications
    };
  }

  return payload;
}

module.exports = { saveTierData, getTierData, composeFinalPayload };
