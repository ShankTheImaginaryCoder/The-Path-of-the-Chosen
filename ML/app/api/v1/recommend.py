from fastapi import APIRouter, HTTPException, Body
from typing import Any, Dict
from app.services.recommend_service import RecommendService
from app.validators.input_valid import InputValidator
from app.validators.output_valid import OutputValidator
from app.core.exceptions import ValidationError

router = APIRouter(tags=["recommendations"])
validatorIn = InputValidator()
validatorOut = OutputValidator()

@router.post("/recommend", response_model=Dict[str, Any])
async def get_recommendation(request: Dict[str, Any] = Body(...)):
    """Get career recommendations based on user input
    
    Validates input against JSON schema before processing.
    """
    # Validate input schema before processing
    try:
        validatorIn.validate(request)
    except ValidationError as e:
        raise HTTPException(status_code=400, detail=str(e))
    
    try:
        service = RecommendService()
        recommendation = await service.generate_recommendation(request)
        try:
            validatorOut.validate(recommendation)
        except Exception as e:
            # TODO: Retry function Here for LLM
            raise HTTPException(status_code=400, detail=str(e))
        return recommendation
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
