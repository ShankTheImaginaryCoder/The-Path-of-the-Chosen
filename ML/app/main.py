from fastapi import FastAPI
from app.api import router as api_router
from app.core.config import Settings

app = FastAPI(title="Career Recommender API")
app.include_router(api_router, prefix="/api")

settings = Settings()

@app.on_event("startup")
async def startup_event():
    # Initialize any resources here (LLM clients, DB connections, etc.)
    app.state.settings = settings

@app.get("/health")
async def health():
    return {"status": "ok"}
