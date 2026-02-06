from typing import Dict, Any
from jsonschema import validate, ValidationError as JsonSchemaValidationError
from app.utils.json_loader import load_json
from app.core.exceptions import ValidationError

class InputValidator:
    """Validates input data against JSON schema"""
    
    def __init__(self, schema_path: str = "app/schemas/input/v1.json"):
        self.schema = load_json(schema_path)
    
    def validate(self, data: Dict[str, Any]) -> bool:
        """Validate data against JSON schema
        
        Args:
            data: Data to validate
        
        Returns:
            True if valid
        
        Raises:
            ValidationError: If validation fails
        """
        try:
            validate(instance=data, schema=self.schema)
            return True
        except JsonSchemaValidationError as e:
            raise ValidationError(f"Schema validation failed: {e.message}")
