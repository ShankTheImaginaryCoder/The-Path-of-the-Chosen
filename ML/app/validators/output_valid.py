from typing import Dict, Any
import logging
from jsonschema import validate, ValidationError as JsonSchemaValidationError
from app.utils.json_loader import load_json
from app.core.exceptions import ValidationError

logger = logging.getLogger(__name__)

class OutputValidator:
    """Validates output data against JSON schema"""
    
    def __init__(self, schema_path: str = "app/schemas/output/v1.json"):
        self.schema = load_json(schema_path)
    
    def validate(self, data: Dict[str, Any]) -> bool:
        """Validate data against schema
        
        Args:
            data: Data to validate (should contain 'response' key with parsed JSON)
        
        Returns:
            True if valid
        
        Raises:
            ValidationError: If validation fails
        """
        # Log incoming data structure
        logger.debug(f"Validating output data with keys: {data.keys() if isinstance(data, dict) else 'not a dict'}")
        
        # Extract the parsed response (from Gemini client)
        # The data dict has structure: {"status": "success", "response": {...}}
        if "response" not in data:
            raise ValidationError("Missing 'response' field in output")
        
        response_data = data.get("response")
        logger.debug(f"Response data type: {type(response_data).__name__}")
        
        # Validate type - response should be a dict (parsed JSON), not a string
        if not isinstance(response_data, dict):
            logger.error(f"Response is not a dict. Type: {type(response_data).__name__}, Value: {response_data}")
            raise ValidationError(
                f"Response must be a parsed JSON object (dict), got {type(response_data).__name__}. "
                f"Value: {repr(response_data)}"
            )
        
        logger.debug(f"Response data keys: {response_data.keys()}")
        
        # Validate the response data against the output schema
        try:
            validate(instance=response_data, schema=self.schema)
            logger.info("Output validation successful")
        except JsonSchemaValidationError as e:
            error_msg = (
                f"Response failed schema validation: {e.message}. "
                f"Path: {' -> '.join(str(p) for p in e.path) or 'root'}"
            )
            logger.error(error_msg)
            raise ValidationError(error_msg)
        
        return True
