from fastapi import APIRouter, HTTPException, Body
from typing import Any, Dict
import logging
from app.services.recommend_service import RecommendService
from app.validators.input_valid import InputValidator
from app.validators.output_valid import OutputValidator
from app.core.exceptions import ValidationError, LLMError

logger = logging.getLogger(__name__)

router = APIRouter(tags=["recommendations"])
validatorIn = InputValidator()
validatorOut = OutputValidator()

@router.post("/recommend", response_model=Dict[str, Any])
async def get_recommendation(request: Dict[str, Any] = Body(...)):
    """Get career recommendations based on user input
    
    Validates input against JSON schema before processing.
    Validates that Gemini response is valid JSON matching output schema.
    """
    # Validate input schema before processing
    try:
        logger.info(f"Validating input request: {request}")
        validatorIn.validate(request)
    except ValidationError as e:
        logger.warning(f"Input validation failed: {str(e)}")
        raise HTTPException(status_code=400, detail=f"Input validation failed: {str(e)}")
    
    try:
        logger.info("Starting recommendation generation")
        service = RecommendService()
        recommendation = await service.generate_recommendation(request)
        
        logger.info(f"Received recommendation response keys: {recommendation.keys() if isinstance(recommendation, dict) else 'not a dict'}")
        
        # Validate that the response is properly formatted JSON
        try:
            validatorOut.validate(recommendation)
            logger.info("Output validation passed")
        except ValidationError as e:
            # Log the error and raise 400 - bad response from LLM
            logger.error(f"Output validation failed: {str(e)}")
            raise HTTPException(
                status_code=400, 
                detail=f"LLM response validation failed: {str(e)}"
            )
        
        # Extract and return the parsed response
        response_data = recommendation.get("response", {})
        logger.info(f"Returning response with keys: {response_data.keys() if isinstance(response_data, dict) else 'not a dict'}")
        return response_data
        
    except HTTPException:
        # Re-raise HTTP exceptions as-is
        raise
    except LLMError as e:
        logger.error(f"LLM error: {str(e)}")
        raise HTTPException(status_code=500, detail=f"LLM error: {str(e)}")
    except Exception as e:
        logger.error(f"Unexpected error: {str(e)}", exc_info=True)
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")
