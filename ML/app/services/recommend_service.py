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
        """Generate career recommendation using LLM
        
        Args:
            request: Dictionary containing skills, experience, education, interests
        
        Returns:
            Dictionary with Gemini response
        """
        # Load system and user prompts separately
        system_prompt, user_prompt = self.prompt_renderer.load_prompts_separate(
            template="career/v1",
            context=request
        )
        
        # Call Gemini with system instruction, user prompt, and input data
        result = await self.llm_client.call(
            system=system_prompt,
            user=user_prompt,
            input_data=request
        )
        
        return result
