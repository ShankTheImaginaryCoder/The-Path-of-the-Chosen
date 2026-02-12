"""API Routes and Endpoints"""
from fastapi import APIRouter
from app.api.v1 import health, recommend

router = APIRouter(prefix="/v1")
router.include_router(health.router)
router.include_router(recommend.router)

__all__ = [
    "router",
]
