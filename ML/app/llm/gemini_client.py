import os
import json
import logging
import re
from typing import Any, Dict
from app.llm.base import LLMClient
from app.llm.retry import retry
from app.core.exceptions import LLMError
from app.core.config import Settings
from app.utils.prompt_renderer import render_prompt
from google import genai
from google.genai import types

logger = logging.getLogger(__name__)

def extract_json_from_text(text: str) -> str:
    """Extract JSON from text that might contain extra content.
    
    Tries multiple approaches:
    1. Direct parsing (if text is pure JSON)
    2. Extract JSON from markdown code blocks
    3. Extract JSON from text using regex
    
    Args:
        text: Text possibly containing JSON
        
    Returns:
        JSON string
        
    Raises:
        Could still fail if no valid JSON found
    """
    text = text.strip()
    
    # Try 1: Direct parsing
    try:
        json.loads(text)
        return text
    except json.JSONDecodeError:
        pass
    
    # Try 2: Extract from markdown code blocks (```json ... ```)
    json_match = re.search(r'```(?:json)?\s*(.*?)\s*```', text, re.DOTALL)
    if json_match:
        potential_json = json_match.group(1).strip()
        try:
            json.loads(potential_json)
            return potential_json
        except json.JSONDecodeError:
            pass
    
    # Try 3: Extract JSON object/array using regex
    # Look for { ... } or [ ... ] at the start
    for match in re.finditer(r'(\{.*\}|\[.*\])', text, re.DOTALL):
        potential_json = match.group(0).strip()
        try:
            json.loads(potential_json)
            return potential_json
        except json.JSONDecodeError:
            continue
    
    # If all else fails, return original text for error handling
    return text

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
            Dictionary containing status and parsed JSON response
        
        Raises:
            LLMError: If API call fails or response is not valid JSON
        """
        try:
            # Render user prompt with input data
            rendered_user_prompt = render_prompt(user, input_data)
            logger.info(f"Calling Gemini with rendered prompt length: {len(rendered_user_prompt)}")
            
            # Create client with API key and use async context manager
            client = genai.Client(api_key=self.api_key)
            async with client.aio as aclient:
                # Call Gemini API with system instruction and user prompt using async client
                try:
                    # Try with JSON response_mime_type first (newer API)
                    response = await aclient.models.generate_content(
                        model="gemini-2.5-flash-lite",
                        config=types.GenerateContentConfig(
                            systemInstruction=system,  # type: ignore
                            response_mime_type="application/json"
                        ),
                        contents=rendered_user_prompt
                    )
                except Exception as json_mode_error:
                    # Fallback: try without response_mime_type if JSON mode not supported
                    logger.warning(f"JSON mode not supported, falling back: {str(json_mode_error)}")
                    response = await aclient.models.generate_content(
                        model="gemini-2.5-flash-lite",
                        config=types.GenerateContentConfig(
                            systemInstruction=system  # type: ignore
                        ),
                        contents=rendered_user_prompt
                    )
                
                # Extract raw response text
                raw_response = response.text.strip()
                logger.info(f"Raw Gemini response (first 300 chars): {raw_response[:300]}")
                
                # Validate response is not empty
                if not raw_response:
                    raise LLMError("Gemini returned an empty response")
                
                # Try to extract JSON from response (handles markdown blocks, etc.)
                try:
                    extracted_json = extract_json_from_text(raw_response)
                    logger.info(f"Extracted JSON (first 200 chars): {extracted_json[:200]}")
                except Exception as extract_error:
                    logger.error(f"Error extracting JSON: {str(extract_error)}")
                    extracted_json = raw_response
                
                # Attempt to parse JSON
                try:
                    parsed_response = json.loads(extracted_json)
                except json.JSONDecodeError as je:
                    logger.error(f"JSON parse error: {str(je)}")
                    logger.error(f"Extracted JSON: {extracted_json}")
                    raise LLMError(f"Gemini response is not valid JSON: {str(je)}. Response: {raw_response}")
                
                # Validate that parsed response is a dict, not a string
                if not isinstance(parsed_response, dict):
                    logger.error(f"Parsed response is not a dict: {type(parsed_response).__name__}. Value: {parsed_response}")
                    raise LLMError(
                        f"Gemini response must be a JSON object (dict), but got {type(parsed_response).__name__}. "
                        f"Response: {raw_response}"
                    )
                
                logger.info(f"Successfully parsed Gemini response with keys: {list(parsed_response.keys())}")
                
                return {
                    "status": "success",
                    "response": parsed_response  # Return parsed JSON, not raw string
                }
        except LLMError as e:
            # Re-raise LLMError as-is
            logger.error(f"LLMError: {str(e)}")
            raise
        except Exception as e:
            logger.error(f"Unexpected error in Gemini client: {str(e)}", exc_info=True)
            raise LLMError(f"Gemini API error: {str(e)}")
