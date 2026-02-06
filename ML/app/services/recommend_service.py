from app.llm.gemini_client import GeminiClient
from app.utils.prompt_renderer import PromptRenderer
from typing import Any, Dict
from pathlib import Path
from app.utils.json_loader import load_json

# Load input schema (for reference/validation if desired)
SCHEMA_INPUT_PATH = Path(__file__).resolve().parents[1] / "schemas" / "input" / "v1.json"
INPUT_SCHEMA = load_json(str(SCHEMA_INPUT_PATH))

class RecommendService:
    def __init__(self):
        self.llm_client = GeminiClient()
        self.prompt_renderer = PromptRenderer()
    
    async def generate_recommendation(self, request: Dict[str, Any]) -> Dict[str, Any]:
        """Generate career recommendation using LLM"""
        prompt = self.prompt_renderer.render(
            template="career/v1",
            context=request
        )
        result = await self.llm_client.call(prompt)
        # If result is already a dict/JSON, return it directly
        return result
