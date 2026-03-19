const router = require("express").Router();
const verifyToken = require("../middleware/authMiddleware");
const userController = require("../controllers/userController");

router.get("/:id", verifyToken, userController.getUser);
router.put("/:id", verifyToken, userController.updateUser);

module.exports = router;
