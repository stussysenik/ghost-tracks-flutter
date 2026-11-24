"""Reference FastAPI backend for Ghost Tracks.

Run: pip install -r requirements.txt && uvicorn main:app --reload --port 8000
The Flutter client switches from its local demo engine to this service by
setting GHOST_BACKEND_URL to this base URL.
"""

from __future__ import annotations

import hashlib
import uuid

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

import engine as e

app = FastAPI(title="Ghost Tracks", version="0.1.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

DEMO_BBOX = (14.42, 50.085, 14.45, 50.1)
DEMO_IDEAS = [
    {"name": "Ghost", "description": "A running ghost outline", "emoji": "👻",
     "estimated_distance_km": 4.2, "difficulty": "moderate",
     "control_points": [{"lng": 14.43, "lat": 50.088}, {"lng": 14.438, "lat": 50.091},
                        {"lng": 14.428, "lat": 50.094}], "target_area": "demo"},
    {"name": "Star Loop", "description": "A five-pointed loop", "emoji": "⭐",
     "estimated_distance_km": 5.0, "difficulty": "easy",
     "control_points": [{"lng": 14.435, "lat": 50.087}, {"lng": 14.44, "lat": 50.093},
                        {"lng": 14.43, "lat": 50.096}], "target_area": "demo"},
]
CREDITS: dict[str, int] = {}


class Coord(BaseModel):
    lng: float
    lat: float


class GenerateBody(BaseModel):
    center: Coord | None = None
    target_distance_km: float = 5
    neighborhood: str | None = None
    count: int = 3


class DescribeBody(BaseModel):
    description: str
    center: Coord | None = None
    target_distance_km: float | None = None
    neighborhood: str | None = None


class AreaBody(BaseModel):
    center: Coord
    target_distance_km: float | None = None


class LicenseBody(BaseModel):
    license_key: str


class CheckoutBody(BaseModel):
    license_key: str
    credits: int = 5


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok", "version": "0.1.0"}


@app.post("/generate")
def generate(body: GenerateBody) -> dict:
    center = (body.center.lng, body.center.lat) if body.center else e.bbox_center(DEMO_BBOX)
    bbox = e.bbox_from_center_km(center, max(5, body.target_distance_km))
    count = max(1, min(body.count, 8))
    candidates = e.generate_for_sport("running", count=count, seed=1)
    ideas = []
    for c in candidates:
        route = e.fit_expr_to_route(c["expr"], bbox, c["label"], "👻",
                                    body.neighborhood or "demo")
        ideas.append({
            "name": c["label"],
            "description": f"Ghost route — {c['shape']['quality']:.2f} quality",
            "emoji": "👻",
            "estimated_distance_km": round(route["grading"]["distanceKm"], 2),
            "difficulty": "easy" if c["shape"]["quality"] > 0.5 else "moderate",
            "control_points": [{"lng": p[0], "lat": p[1]} for p in route["coordinates"]],
            "target_area": body.neighborhood or "demo",
        })
    return {"ideas": ideas, "neighborhood": body.neighborhood or "demo",
            "bbox": e.bbox_dict(bbox)}


@app.post("/describe")
def describe(body: DescribeBody) -> dict:
    seed = int.from_bytes(hashlib.sha256(body.description.encode()).digest()[:4], "big")
    center = (body.center.lng, body.center.lat) if body.center else e.bbox_center(DEMO_BBOX)
    bbox = e.bbox_from_center_km(center, body.target_distance_km or 5)
    candidate = e.generate_for_sport("running", count=1, seed=seed)[0]
    route = e.fit_expr_to_route(candidate["expr"], bbox, candidate["label"], "👻",
                                body.neighborhood or "demo")
    coords = [tuple(p) for p in route["coordinates"]]
    try:
        snapped = e.osrm_snap(coords, "running")
        meters = e.path_length_meters(snapped)
        is_loop = ((snapped[-1][0] - snapped[0][0]) ** 2 +
                   (snapped[-1][1] - snapped[0][1]) ** 2) ** 0.5 < 0.0005
    except Exception:
        snapped, meters, is_loop = coords, route["distanceMeters"], route["grading"]["isLoop"]
    shape = {
        "name": candidate["label"], "description": body.description, "emoji": "👻",
        "estimated_distance_km": meters / 1000, "difficulty": "moderate",
        "control_points": [{"lng": p[0], "lat": p[1]} for p in coords],
        "target_area": body.neighborhood or "demo",
    }
    return {
        "shape": shape, "neighborhood": body.neighborhood or "demo",
        "bbox": e.bbox_dict(bbox),
        "similarity_score": candidate["shape"]["quality"],
        "routed_coordinates": [list(p) for p in snapped],
        "distance_km": meters / 1000,
        "duration_minutes": round(meters / 1000 * 12),
        "target_distance_km": body.target_distance_km,
        "best_effort": body.target_distance_km is not None,
        "repeat_ratio": candidate["shape"]["turnComplexity"],
        "is_loop": is_loop,
        "shape_is_closed": route["grading"]["shapeIsClosed"],
    }


@app.post("/area/check")
def check_area(body: AreaBody) -> dict:
    bbox = e.bbox_from_center_km((body.center.lng, body.center.lat),
                                 body.target_distance_km or 5)
    return {"ok": True, "bbox": e.bbox_dict(bbox), "way_count": None,
            "message": "demo area accepted"}


@app.post("/billing/claim")
def claim(body: LicenseBody) -> dict:
    CREDITS.setdefault(body.license_key, 3)
    return {"licensed": True, "remaining": CREDITS[body.license_key]}


@app.get("/billing/status")
def status(license_key: str) -> dict:
    return {"licensed": True, "remaining": CREDITS.get(license_key, 0)}


@app.post("/billing/consume")
def consume(body: LicenseBody) -> dict:
    remaining = CREDITS.get(body.license_key, 0)
    if remaining <= 0:
        return {"ok": False, "remaining": 0}
    CREDITS[body.license_key] = remaining - 1
    return {"ok": True, "remaining": remaining - 1}


@app.post("/billing/checkout")
def checkout(body: CheckoutBody) -> dict:
    return {"session_url": "", "session_id": f"demo-{uuid.uuid4()}"}
