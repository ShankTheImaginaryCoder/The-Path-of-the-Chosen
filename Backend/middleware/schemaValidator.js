const Ajv = require('ajv');
const fs = require('fs');
const path = require('path');
const logger = require('../utils/logger');

// Load the input schema from the ML directory (v2 = tiered architecture)
const schemaPath = path.join(__dirname, '../../ML/app/schemas/input/v2.json');
let inputSchema;
try {
  inputSchema = JSON.parse(fs.readFileSync(schemaPath, 'utf-8'));
} catch (err) {
  logger.error('Failed to load ML input schema', { schemaPath, error: err.message });
  throw new Error(`Cannot load ML schema from ${schemaPath}: ${err.message}`);
}

const ajv = new Ajv({ allErrors: true, strict: false });
const validate = ajv.compile(inputSchema);

/**
 * Middleware to strictly validate request body against ML input schema (v2).
 * Rejects requests with missing, extra, or malformed fields.
 * Uses tiered architecture (tier_1_data required, tier_2/3 optional).
 */
function validateMLInputSchema(req, res, next) {
  const { ERROR_CODES, createErrorResponse } = require('../constants/errorCodes');

  const valid = validate(req.body);
  if (!valid) {
    // Collect error details
    const details = validate.errors.map(err => ({
      field: err.instancePath || err.schemaPath,
      message: err.message
    }));
    
    logger.warn('ML input schema validation failed', {
      uid: req.user?.uid,
      errorCount: details.length,
      firstError: details[0]
    });

    const response = createErrorResponse(ERROR_CODES.VALIDATION_FAILED, details);
    return res.status(400).json(response);
  }

  // Validation passed — attach the validated (cleaned) body to request
  req.validatedBody = req.body;
  next();
}

module.exports = { validateMLInputSchema };