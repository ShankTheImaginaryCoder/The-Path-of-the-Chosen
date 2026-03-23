from fastapi import APIRouter, HTTPException, Body
from typing import Any, Dict
from app.services.recommend_v3_service import RecommendV3Service


router = APIRouter(tags=["recommendations_v3"])


@router.post("/recommend", response_model=Dict[str, Any])
async def get_recommendation_v3(request: Dict[str, Any] = Body(...)):
    """Get career recommendations based on user input using v3 pipeline
    
    This v3 version uses:
    1. Student Profile Synthesis
    2. Pinecone Vector Search (career-indexes)
    3. Deep LLM Reasoning
    4. Multi-factor analysis and Roadmap generation
    """

    try:
        service = RecommendV3Service()
        recommendation = await service.generate_recommendation(request)
        

        return recommendation.get("response", recommendation)
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
