import os
import json
from typing import Any, Dict
from app.llm.base import LLMClient
from app.llm.retry import retry
from app.core.exceptions import LLMError
from app.core.config import Settings
from app.utils.prompt_renderer import render_prompt
from google import genai
from google.genai import types

class GeminiClient(LLMClient):
    """Client for Google Gemini API"""
    
    def __init__(self):
        self.settings = Settings()
        # Initialize Gemini client with API key
        self.api_key = self.settings.GEMINI_API_KEY
        if not self.api_key or self.api_key == "dummy":
            raise LLMError("GEMINI_API_KEY not set in environment")
    
    @retry(max_attempts=3, delay=1.0, backoff=2.0)
    async def call(self, system: str, user: str, input_data: Dict[str, Any]) -> Dict[str, Any]:
        """Call Gemini API with system instruction, user prompt, and input data
        
        Args:
            system: System instruction that guides the model behavior
            user: User prompt template with {placeholders}
            input_data: Dictionary containing values for prompt placeholders
        
        Returns:
            Dictionary containing status and Gemini response
        
        Raises:
            LLMError: If API call fails
        """
        try:
            # Render user prompt with input data
            rendered_user_prompt = render_prompt(user, input_data)
            
            # Create client with API key and use async context manager
            client = genai.Client(api_key=self.api_key)
            async with client.aio as aclient:
                # Call Gemini API with system instruction and user prompt using async client
                response = await aclient.models.generate_content(
                    model="gemini-2.5-flash-lite",
                    config=types.GenerateContentConfig(
                        systemInstruction=system  # type: ignore
                    ),
                    contents=rendered_user_prompt
                )
                
                return {
                    "status": "success",
                    "response": response.text
                }
        except Exception as e:
            raise LLMError(f"Gemini API error: {str(e)}")
