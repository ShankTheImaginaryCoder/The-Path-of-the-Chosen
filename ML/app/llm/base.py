from abc import ABC, abstractmethod
from typing import Any, Dict

class LLMClient(ABC):
    @abstractmethod
    async def call(self, prompt: str, **kwargs) -> Dict[str, Any]:
        """Send a prompt to the model and return a parsed JSON-compatible result."""
        raise NotImplementedError
