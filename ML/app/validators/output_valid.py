from typing import Dict, Any
from app.utils.json_loader import load_json
from app.core.exceptions import ValidationError

class OutputValidator:
    """Validates output data against JSON schema"""
    
    def __init__(self, schema_path: str = "app/schemas/output/v1.json"):
        self.schema = load_json(schema_path)
    
    def validate(self, data: Dict[str, Any]) -> bool:
        """Validate data against schema
        
        Args:
            data: Data to validate
        
        Returns:
            True if valid
        
        Raises:
            ValidationError: If validation fails
        """
        required_fields = self.schema.get("required", [])
        
        for field in required_fields:
            if field not in data:
                raise ValidationError(f"Missing required field in output: {field}")
        
        return True
