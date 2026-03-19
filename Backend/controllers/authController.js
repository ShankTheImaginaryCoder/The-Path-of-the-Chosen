const { admin, db } = require("../config/firebase");

exports.verifyToken = async (req, res) => {
  try {
    const uid = req.user.uid;

    const userRef = db.collection("users").doc(uid);
    const doc = await userRef.get();

    if (!doc.exists) {
      await userRef.set({
        uid,
        email: req.user.email,
        createdAt: new Date(),
      });
    }

    res.json({
      success: true,
      uid,
      email: req.user.email,
    });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
};
