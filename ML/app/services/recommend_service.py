from app.llm.openai_client import OpenAIClient
from app.utils.prompt_renderer import PromptRenderer
from typing import Any, Dict
import json


class RecommendService:
    def __init__(self):
        self.llm_client = OpenAIClient()
        self.prompt_renderer = PromptRenderer()
    
    async def generate_recommendation(self, request: Dict[str, Any]) -> Dict[str, Any]:
        """Generate career recommendation using LLM
        
        Args:
            request: Dictionary containing skills, experience, education, interests
        
        Returns:
            Dictionary with OpenAI response
        """
        # Convert request completely into a json string variable for prompting
        format_context = {"student_data_json": json.dumps(request, indent=2)}
        
        # Load system and user prompts separately
        system_prompt, user_prompt = self.prompt_renderer.load_prompts_separate(
            template="career/v1",
            context=format_context
        )
        
        # Call OpenAI with system instruction, user prompt, and input data
        result = await self.llm_client.call(
            system=system_prompt,
            user=user_prompt,
            input_data=request
        )
        
        return result
