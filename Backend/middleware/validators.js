const { body, param, validationResult } = require('express-validator');

/**
 * Middleware that checks express-validator results and returns 400 on failure.
 */
function handleValidationErrors(req, res, next) {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ error: 'Validation failed', details: errors.array() });
  }
  next();
}

// Profile create / update
const validateProfile = [
  body('name')
    .optional()
    .isString().withMessage('name must be a string')
    .trim()
    .isLength({ max: 200 }).withMessage('name must be at most 200 characters'),
  body('education')
    .optional()
    .isString().withMessage('education must be a string')
    .trim()
    .isLength({ max: 500 }).withMessage('education must be at most 500 characters'),
  handleValidationErrors
];

// Recommendation POST input
const validateRecommendation = [
  body('skills')
    .optional()
    .isArray().withMessage('skills must be an array'),
  body('skills.*')
    .optional()
    .isString().withMessage('each skill must be a string'),
  body('interests')
    .optional()
    .isArray().withMessage('interests must be an array'),
  body('interests.*')
    .optional()
    .isString().withMessage('each interest must be a string'),
  body('education')
    .optional()
    .isString().withMessage('education must be a string'),
  body('preferences')
    .optional()
    .isArray().withMessage('preferences must be an array'),
  body('preferences.*')
    .optional()
    .isString().withMessage('each preference must be a string'),
  handleValidationErrors
];

// ID parameter
const validateId = [
  param('id')
    .isString().withMessage('id must be a string')
    .trim()
    .notEmpty().withMessage('id is required'),
  handleValidationErrors
];

module.exports = {
  validateProfile,
  validateRecommendation,
  validateId,
  handleValidationErrors
};
