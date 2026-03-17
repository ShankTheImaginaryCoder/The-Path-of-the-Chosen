const { db } = require('../config/firebase');

const sanitizeArray = (arr) =>
  (Array.isArray(arr) ? arr : []).map(s => String(s).trim().slice(0, 120)).filter(Boolean);

async function savePreferences(req, res) {
  try {
    const uid = req.user.uid;
    if ((req.body.skills && !Array.isArray(req.body.skills)) || (req.body.interests && !Array.isArray(req.body.interests))) {
      return res.status(400).json({ error: 'skills and interests must be arrays' });
    }
    const skills = sanitizeArray(req.body.skills);
    const interests = sanitizeArray(req.body.interests);

    await db.collection('users').doc(uid).collection('preferences').doc('main').set({
      skills, interests, updatedAt: new Date()
    }, { merge: true });

    return res.json({ message: 'Preferences saved successfully' });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'Internal server error' });
  }
}

async function getPreferences(req, res) {
  try {
    const uid = req.user.uid;
    const doc = await db.collection('users').doc(uid).collection('preferences').doc('main').get();
    if (!doc.exists) return res.json({ skills: [], interests: [] });
    return res.json(doc.data());
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'Internal server error' });
  }
}

module.exports = { savePreferences, getPreferences };
