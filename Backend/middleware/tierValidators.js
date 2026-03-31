const Joi = require('joi');
const { ERROR_CODES, createErrorResponse } = require('../constants/errorCodes');

/**
 * Tier 1 Assessment Input Schema
 * Contains basic student profile questions
 */
const tier1Schema = Joi.object({
  grade_level: Joi.string()
    .valid('MIDDLE_SCHOOL', 'HIGH_SCHOOL', 'UNDERGRAD')
    .required()
    .messages({
      'any.only': 'Grade level must be MIDDLE_SCHOOL, HIGH_SCHOOL, or UNDERGRAD',
      'any.required': 'Grade level is required'
    }),
  
  // Tier 1 data — can vary based on frontend, but must be present
  tier_1_data: Joi.object().required().messages({
    'any.required': 'Tier 1 data is required'
  })
}).unknown(false).messages({
  'object.unknown': 'Request contains unexpected fields'
});

/**
 * Tier 2 Assessment Input Schema
 * Contains tier 1 data + tier 2 specific questions
 */
const tier2Schema = Joi.object({
  grade_level: Joi.string()
    .valid('MIDDLE_SCHOOL', 'HIGH_SCHOOL', 'UNDERGRAD')
    .required()
    .messages({
      'any.only': 'Grade level must be MIDDLE_SCHOOL, HIGH_SCHOOL, or UNDERGRAD',
      'any.required': 'Grade level is required'
    }),
  
  // Tier 1 data — should already exist in DB, but can be passed for clarity
  tier_1_data: Joi.object().optional(),
  
  // Tier 2 data — new assessment data
  tier_2_data: Joi.object().required().messages({
    'any.required': 'Tier 2 data is required'
  })
}).unknown(false).messages({
  'object.unknown': 'Request contains unexpected fields'
});

/**
 * Tier 3 Assessment Input Schema
 * Contains tier 1 + tier 2 data + tier 3 clarifications
 */
const tier3Schema = Joi.object({
  grade_level: Joi.string()
    .valid('MIDDLE_SCHOOL', 'HIGH_SCHOOL', 'UNDERGRAD')
    .required()
    .messages({
      'any.only': 'Grade level must be MIDDLE_SCHOOL, HIGH_SCHOOL, or UNDERGRAD',
      'any.required': 'Grade level is required'
    }),
  
  // Tier 1 & 2 data — should already exist, but can be passed for clarity
  tier_1_data: Joi.object().optional(),
  tier_2_data: Joi.object().optional(),
  
  // Tier 3 data — clarifications/follow-ups
  tier_3_data: Joi.object().required().messages({
    'any.required': 'Tier 3 data (clarifications) is required'
  })
}).unknown(false).messages({
  'object.unknown': 'Request contains unexpected fields'
});

// Create validators
const tier1Validator = Joi.compile(tier1Schema);
const tier2Validator = Joi.compile(tier2Schema);
const tier3Validator = Joi.compile(tier3Schema);

/**
 * Middleware to validate Tier 1 assessment request.
 * 
 * @param {object} req - Express request
 * @param {object} res - Express response
 * @param {function} next - Express next
 */
function validateTier1(req, res, next) {
  const { error, value } = tier1Validator.validate(req.body, {
    abortEarly: false,
    stripUnknown: true
  });

  if (error) {
    const details = error.details.map(d => ({
      field: d.path.join('.') || d.label,
      message: d.message
    }));
    const response = createErrorResponse(ERROR_CODES.VALIDATION_FAILED, details);
    return res.status(400).json(response);
  }

  // Attach validated value to request
  req.validatedBody = value;
  next();
}

/**
 * Middleware to validate Tier 2 assessment request.
 * 
 * @param {object} req - Express request
 * @param {object} res - Express response
 * @param {function} next - Express next
 */
function validateTier2(req, res, next) {
  const { error, value } = tier2Validator.validate(req.body, {
    abortEarly: false,
    stripUnknown: true
  });

  if (error) {
    const details = error.details.map(d => ({
      field: d.path.join('.') || d.label,
      message: d.message
    }));
    const response = createErrorResponse(ERROR_CODES.VALIDATION_FAILED, details);
    return res.status(400).json(response);
  }

  req.validatedBody = value;
  next();
}

/**
 * Middleware to validate Tier 3 assessment request.
 * 
 * @param {object} req - Express request
 * @param {object} res - Express response
 * @param {function} next - Express next
 */
function validateTier3(req, res, next) {
  const { error, value } = tier3Validator.validate(req.body, {
    abortEarly: false,
    stripUnknown: true
  });

  if (error) {
    const details = error.details.map(d => ({
      field: d.path.join('.') || d.label,
      message: d.message
    }));
    const response = createErrorResponse(ERROR_CODES.VALIDATION_FAILED, details);
    return res.status(400).json(response);
  }

  req.validatedBody = value;
  next();
}

module.exports = {
  validateTier1,
  validateTier2,
  validateTier3
};
