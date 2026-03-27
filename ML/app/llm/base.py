from abc import ABC, abstractmethod
from typing import Any, Dict

class LLMClient(ABC):
    """Abstract base class for LLM service providers"""
    
    @abstractmethod
    async def call(self, system: str, user: str, input_data: Dict[str, Any]) -> Dict[str, Any]:
        """Send a request to the LLM with system instruction, user prompt, and input data.
        
        Args:
            system: System instruction that guides the model behavior
            user: User prompt template with {placeholders}
            input_data: Dictionary containing values for prompt placeholders
        
        Returns:
            Dictionary containing the LLM response with status and response fields
        
        Raises:
            LLMError: If the API call fails
        """
        raise NotImplementedError
