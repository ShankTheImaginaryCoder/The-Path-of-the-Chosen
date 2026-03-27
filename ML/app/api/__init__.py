"""API Routes and Endpoints"""
from fastapi import APIRouter
from app.api.v1 import health, recommend as recommend_v1
from app.api.v2 import recommend as recommend_v2
from app.api.v3 import recommend as recommend_v3

router = APIRouter()

# v1 routes
router.include_router(health.router, prefix="/v1")
router.include_router(recommend_v1.router, prefix="/v1")

# v2 routes
router.include_router(recommend_v2.router, prefix="/v2")

# v3 routes
router.include_router(recommend_v3.router, prefix="/v3")

__all__ = [
    "router",
]
