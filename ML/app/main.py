from fastapi import FastAPI
import logging
from app.api import router as api_router
from app.core.config import Settings
from app.core.logging import setup_logging

# Initialize logging
logger = setup_logging(log_level="INFO")

app = FastAPI(title="Career Recommender API")
app.include_router(api_router, prefix="/api")

settings = Settings()

logger.info("Initializing Career Recommender API")

@app.on_event("startup")
async def startup_event():
    # Initialize any resources here (LLM clients, DB connections, etc.)
    app.state.settings = settings
    logger.info("Application startup complete")

@app.get("/health")
async def health():
    return {"status": "ok"}

logger.info("Application initialized successfully")
