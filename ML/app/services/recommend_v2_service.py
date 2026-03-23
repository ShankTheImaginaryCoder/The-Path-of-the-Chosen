import json
from typing import Any, Dict
from app.llm.openai_client import OpenAIClient
from app.utils.prompt_renderer import PromptRenderer

class RecommendV2Service:
    """Service for Tier 2 Moderate Depth Analysis.
    Simulates ML clustering and LLM reasoning.
    """
    def __init__(self):
        self.llm_client = OpenAIClient()
        self.prompt_renderer = PromptRenderer()
    
    async def generate_tier2_recommendation(self, request: Dict[str, Any]) -> Dict[str, Any]:
        """Generate Tier 2 career recommendations using an LLM to simulate ML pipeline.
        
        Args:
            request: Dictionary containing detailed academic history, personality assessment, skills, etc.
        
        Returns:
            Dictionary with JSON recommendations (3-5 items, match reasoning, cluster insights).
        """
        # Convert request completely into a json string variable for prompting
        format_context = {"student_data_json": json.dumps(request, indent=2)}
        
        # Load system and user prompts specifically for v2
        system_prompt, user_prompt = self.prompt_renderer.load_prompts_separate(
            template="career/v2",
            context=format_context
        )
        
        # Call LLM client to simulate ML logic and return detailed paths
        result = await self.llm_client.call(
            system=system_prompt,
            user=user_prompt,
            input_data=request
        )
        
        return result
