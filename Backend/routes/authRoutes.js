const router = require("express").Router();
const verifyToken = require("../middleware/authMiddleware");
const { verifyToken: verify } = require("../controllers/authController");

router.post("/verify-token", verifyToken, verify);

module.exports = router;
