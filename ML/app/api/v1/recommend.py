from fastapi import APIRouter, HTTPException, Body
from typing import Any, Dict
from app.services.recommend_service import RecommendService


router = APIRouter(tags=["recommendations"])


@router.post("/recommend", response_model=Dict[str, Any])
async def get_recommendation(request: Dict[str, Any] = Body(...)):
    """Get career recommendations based on user input
    
    Validates input against JSON schema before processing.
    """

    try:
        service = RecommendService()
        recommendation = await service.generate_recommendation(request)

        return recommendation
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
