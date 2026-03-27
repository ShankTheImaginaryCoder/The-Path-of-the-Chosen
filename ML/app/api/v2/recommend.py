from fastapi import APIRouter, HTTPException, Body
from typing import Any, Dict
from app.services.recommend_v2_service import RecommendV2Service

router = APIRouter(tags=["recommendations-tier2"])

@router.post("/recommend", response_model=Dict[str, Any])
async def get_tier2_recommendation(request: Dict[str, Any] = Body(...)):
    """Get Tier 2 Moderate Depth Analysis career recommendations.
    
    Takes comprehensive academic history, personality, skills, and preferences
    to simulate a clustering + LLM analysis pipeline.
    """
    try:
        service = RecommendV2Service()
        recommendation = await service.generate_tier2_recommendation(request)

        return recommendation
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
