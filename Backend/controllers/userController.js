const { db } = require('../config/firebase');

async function createUser(req, res) {
  try {
    const uid = req.user.uid;
    const email = req.user.email || '';
    const userRef = db.collection('users').doc(uid);
    let doc = await userRef.get();
    if (!doc.exists) {
      const userObj = { uid, email, name: '', education: '', createdAt: new Date(), updatedAt: new Date() };
      await userRef.set(userObj);
      doc = await userRef.get();
    }
    // Always return normalized user object
    const data = doc.data() || {};
    return res.json({
      uid: data.uid || uid,
      email: data.email || email,
      name: data.name || '',
      education: data.education || '',
      createdAt: data.createdAt || null,
      updatedAt: data.updatedAt || null
    });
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
    const data = doc.data() || {};
    return res.json({
      uid: data.uid || uid,
      email: data.email || '',
      name: data.name || '',
      education: data.education || '',
      createdAt: data.createdAt || null,
      updatedAt: data.updatedAt || null
    });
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
    // Return updated user object
    const doc = await db.collection('users').doc(uid).get();
    const data = doc.data() || {};
    return res.json({
      uid: data.uid || uid,
      email: data.email || '',
      name: data.name || '',
      education: data.education || '',
      createdAt: data.createdAt || null,
      updatedAt: data.updatedAt || null
    });
  } catch(err) {
    console.error(err);
    return res.status(500).json({ error: 'Internal server error' });
  }
}

module.exports = { createUser, getUser, updateUser };
