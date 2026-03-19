const router = require("express").Router();
const verifyToken = require("../middleware/authMiddleware");
const controller = require("../controllers/recommendController");

router.post("/", verifyToken, controller.recommend);
router.get("/:userId", verifyToken, controller.getUserRecommendations);

module.exports = router;
