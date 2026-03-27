import os
import json
import logging
import re
from typing import Any, Dict
from openai import AsyncOpenAI
from app.llm.base import LLMClient
from app.llm.retry import retry
from app.core.exceptions import LLMError
from app.core.config import Settings
from app.utils.prompt_renderer import render_prompt

logger = logging.getLogger(__name__)

def extract_json_from_text(text: str) -> str:
    """Extract JSON from text that might contain extra content."""
    text = text.strip()
    
    # Remove reasoning blocks common in models like DeepSeek-R1 or Phi-4 reasoning
    text = re.sub(r'<think>.*?</think>', '', text, flags=re.DOTALL).strip()
    
    # Clean invalid escapes like C:\path -> C:\\path (only escape backslashes not followed by valid JSON escape character)
    text = re.sub(r'\\(?![/u"\\bfnrt])', r'\\\\', text)
    
    # Try 1: Direct parsing
    try:
        json.loads(text, strict=False)
        return text
    except json.JSONDecodeError:
        pass
    
    # Try 2: Extract from markdown code blocks (```json ... ```)
    json_match = re.search(r'```(?:json)?\s*(.*?)\s*```', text, re.DOTALL)
    if json_match:
        potential_json = json_match.group(1).strip()
        try:
            json.loads(potential_json, strict=False)
            return potential_json
        except json.JSONDecodeError:
            pass
    
    # Try 3: Extract JSON object/array using outermost braces/brackets
    first_brace = text.find('{')
    last_brace = text.rfind('}')
    if first_brace != -1 and last_brace != -1 and last_brace > first_brace:
        potential_json = text[first_brace:last_brace+1]
        try:
            json.loads(potential_json, strict=False)
            return potential_json
        except json.JSONDecodeError:
            pass

    first_bracket = text.find('[')
    last_bracket = text.rfind(']')
    if first_bracket != -1 and last_bracket != -1 and last_bracket > first_bracket:
        potential_json = text[first_bracket:last_bracket+1]
        try:
            json.loads(potential_json, strict=False)
            return potential_json
        except json.JSONDecodeError:
            pass
            
    return text

class OpenAIClient(LLMClient):
    """Client for NVIDIA API (OpenAI-compatible)"""
    
    def __init__(self):
        self.settings = Settings()
        # Prioritize NVIDIA_API_KEY, fallback to OPENAI_API_KEY
        self.api_key = self.settings.NVIDIA_API_KEY if self.settings.NVIDIA_API_KEY != "dummy" else self.settings.OPENAI_API_KEY
        self.base_url = self.settings.OPENAI_BASE_URL
        self.model = self.settings.OPENAI_MODEL
        
        if self.api_key == "DUMMY" or self.api_key == "dummy":
            logger.warning("NVIDIA/OPENAI API key is dummy. Please check your .env")
            
        self.client = AsyncOpenAI(
            api_key=self.api_key,
            base_url=self.base_url
        )
    
    @retry(max_attempts=3, delay=1.0, backoff=2.0)
    async def call(self, system: str, user: str, input_data: Dict[str, Any]) -> Dict[str, Any]:
        """Call OpenAI API with system instruction, user prompt, and input data"""
        try:
            rendered_user_prompt = render_prompt(user, input_data)
            logger.info(f"Calling OpenAI ({self.model}) with rendered prompt length: {len(rendered_user_prompt)}")
            
            # Ensure system prompt explicitly requests valid JSON
            system = system.strip()
            if "json" not in system.lower():
                system += "\n\nIMPORTANT: You must respond ONLY with a valid JSON object. Do not include markdown formatting or any other text before/after the JSON."
            
            response = await self.client.chat.completions.create(
                model=self.model,
                messages=[
                    {"role": "system", "content": system},
                    {"role": "user", "content": rendered_user_prompt}
                ],
                temperature=0.6,
                top_p=0.95,
                max_tokens=8192
            )
            
            raw_response = response.choices[0].message.content.strip()
            logger.info(f"Raw OpenAI response (first 300 chars): {raw_response[:300]}")
            
            if not raw_response:
                raise LLMError("OpenAI returned an empty response")
            
            try:
                extracted_json = extract_json_from_text(raw_response)
                parsed_response = json.loads(extracted_json, strict=False)
            except json.JSONDecodeError as je:
                logger.error(f"JSON parse error: {str(je)}")
                raise LLMError(f"OpenAI response is not valid JSON: {str(je)}")
            
            if not isinstance(parsed_response, dict):
                raise LLMError(f"OpenAI response must be a JSON object, got {type(parsed_response).__name__}")
            
            return {
                "status": "success",
                "response": parsed_response
            }
        except Exception as e:
            logger.error(f"Error in OpenAI client: {str(e)}", exc_info=True)
            raise LLMError(f"OpenAI API error: {str(e)}")
