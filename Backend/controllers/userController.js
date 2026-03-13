const { db } = require('../config/firebase');

async function createUser(req, res) {
  try {
    const uid = req.user.uid;
    const email = req.user.email || '';
    const userRef = db.collection('users').doc(uid);
    const doc = await userRef.get();
    if (!doc.exists) {
      await userRef.set({ uid, email, name: '', education: '', createdAt: new Date(), updatedAt: new Date() });
    }
    return res.json({ message: 'User created or exists' });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'Internal server error' });
  }
}

async function getUser(req, res) {
  try {
    const uid = req.user.uid;
    const doc = await db.collection('users').doc(uid).get();
    if (!doc.exists) return res.status(404).json({ error: 'User not found' });
    return res.json(doc.data());
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'Internal server error' });
  }
}

async function updateUser(req, res) {
  try {
    const uid = req.user.uid;
    const { name, education } = req.body;
    await db.collection('users').doc(uid).update({ name, education, updatedAt: new Date() });
    return res.json({ message: 'Profile updated' });
  } catch(err) {
    console.error(err);
    return res.status(500).json({ error: 'Internal server error' });
  }
}

module.exports = { createUser, getUser, updateUser };
