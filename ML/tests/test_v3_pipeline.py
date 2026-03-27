import asyncio
import json
import logging
import sys
from pathlib import Path

# Add project root to path
project_root = Path(__file__).resolve().parents[1]
sys.path.append(str(project_root))

from app.services.recommend_v3_service import RecommendV3Service
from app.core.config import Settings

# Setup logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

async def test_v3_pipeline():
    settings = Settings()
    
    # Check if essential keys are missing
    missing_keys = []
    if settings.NVIDIA_API_KEY == "dummy" and settings.OPENAI_API_KEY == "DUMMY":
        missing_keys.append("NVIDIA_API_KEY or OPENAI_API_KEY")
    if settings.PINECONE_API_KEY == "dummy":
        missing_keys.append("PINECONE_API_KEY")
        
    if missing_keys:
        logger.error(f"Missing required environment variables: {', '.join(missing_keys)}")
        logger.info("Please set these in your .env file to run the test.")
        return

    # Sample student data (v1 compatible)
    sample_request = {
        "skills": ["Python", "Machine Learning", "Data Analysis", "SQL"],
        "interests": ["Artificial Intelligence", "Predictive Modeling", "Product Development"],
        "education": "B.Tech in Computer Science",
        "experience": "Fresher"
    }

    logger.info("Starting v3 pipeline test...")
    service = RecommendV3Service()
    
    try:
        recommendation = await service.generate_recommendation(sample_request)
        
        logger.info("Successfully generated recommendation!")
        print("\n=== Pipeline Results ===")
        print(json.dumps(recommendation.get("response", recommendation), indent=2))
        
    except Exception as e:
        logger.error(f"Test failed with error: {str(e)}", exc_info=True)

if __name__ == "__main__":
    asyncio.run(test_v3_pipeline())
