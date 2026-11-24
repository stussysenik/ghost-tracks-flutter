"""Pure Ghost Tracks geometry/eval engine — mirrors the Flutter client exactly.

Client badges and backend scoreboard MUST agree from the same inputs. No I/O
except the two explicitly named network helpers (osrm_snap, nominatim_search).
"""

from __future__ import annotations

import json
import math
import urllib.parse
import urllib.request
from typing import Any, Callable

LngLat = tuple[float, float]  # (lng, lat)
BBox = tuple[float, float, float, float]  # min_lng, min_lat, max_lng, max_lat
Point = tuple[float, float]  # normalized 0..1, origin top-left

TAU = 2 * math.pi
EPS = 1e-6

GHOST_NAMES = [
    "Midnight Fox", "Paper Crane", "Amber Hare", "Quiet Comet", "Neon Sparrow",
    "Velvet Wolf", "Glass Koi", "Cinder Moth", "Lantern Owl", "Marble Hare",
    "Echo Hound", "Fog Swan", "Ember Lynx", "Willow Wisp", "Copper Raven",
    "Silent Orca", "Dune Cat", "Plume Heron", "Sable Stag", "Drift Jelly",
]

SPORT_PROFILES = {
    "running": {"prefers_loop": True, "typical": (3, 21), "icon": "🏃"},
    "cycling": {"prefers_loop": True, "typical": (15, 100), "icon": "🚴"},
    "hiking": {"prefers_loop": False, "typical": (5, 30), "icon": "🥾"},
    "trail": {"prefers_loop": True, "typical": (5, 25), "icon": "🌲"},
    "walking": {"prefers_loop": False, "typical": (2, 10), "icon": "🚶"},
}

MAX_WAYPOINTS = 25
OSRM_BASE = "https://routing.openstreetmap.de"


# ---------------------------------------------------------------- geo

def haversine_meters(a: LngLat, b: LngLat) -> float:
    r = 6_371_000
    d_lat, d_lng = math.radians(b[1] - a[1]), math.radians(b[0] - a[0])
    lat1, lat2 = math.radians(a[1]), math.radians(b[1])
    h = math.sin(d_lat / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin(d_lng / 2) ** 2
    return 2 * r * math.asin(math.sqrt(h))


def path_length_meters(coords: list[LngLat]) -> float:
    return sum(haversine_meters(coords[i - 1], coords[i]) for i in range(1, len(coords)))


def bbox_of(coords: list[LngLat]) -> BBox:
    if not coords:
        raise ValueError("bboxOf: empty coordinate list")
    lngs, lats = zip(*coords)
    return (min(lngs), min(lats), max(lngs), max(lats))


def pad_bbox(bbox: BBox, fraction: float = 0.15) -> BBox:
    d_lng = (bbox[2] - bbox[0]) * fraction or 0.002
    d_lat = (bbox[3] - bbox[1]) * fraction or 0.002
    return (bbox[0] - d_lng, bbox[1] - d_lat, bbox[2] + d_lng, bbox[3] + d_lat)


def normalized_to_lnglat(p: Point, bbox: BBox) -> LngLat:
    x = min(1, max(0, p[0]))
    y = min(1, max(0, p[1]))
    return (bbox[0] + x * (bbox[2] - bbox[0]), bbox[3] - y * (bbox[3] - bbox[1]))


def bbox_center(bbox: BBox) -> LngLat:
    return ((bbox[0] + bbox[2]) / 2, (bbox[1] + bbox[3]) / 2)


def clamp_bbox_span_km(bbox: BBox, max_span_km: float) -> BBox:
    cx, cy = bbox_center(bbox)
    km_per_lng = 111.32 * math.cos(math.radians(cy)) or 1e-9
    half_lat = min((bbox[3] - bbox[1]) / 2, max_span_km / 2 / 111.32)
    half_lng = min((bbox[2] - bbox[0]) / 2, max_span_km / 2 / km_per_lng)
    return (cx - half_lng, cy - half_lat, cx + half_lng, cy + half_lat)


def bbox_from_center_km(center: LngLat, km: float) -> BBox:
    d_lat = km / 2 / 111.32
    d_lng = km / 2 / (111.32 * math.cos(math.radians(center[1])) or 1e-9)
    return (center[0] - d_lng, center[1] - d_lat, center[0] + d_lng, center[1] + d_lat)


def bbox_dict(bbox: BBox) -> dict[str, float]:
    return {"min_lng": bbox[0], "min_lat": bbox[1], "max_lng": bbox[2], "max_lat": bbox[3]}


def bbox_tuple(d: dict[str, Any]) -> BBox:
    return (float(d["min_lng"]), float(d["min_lat"]), float(d["max_lng"]), float(d["max_lat"]))


# ---------------------------------------------------------------- shape DSL

def expr_is_closed(expr: dict[str, Any]) -> bool:
    kind = expr["kind"]
    if kind == "loop":
        return True
    if kind == "compose":
        parts = expr["parts"]
        return bool(parts) and all(expr_is_closed(p) for p in parts)
    if kind in ("repeat", "transform"):
        return expr_is_closed(expr["child"])
    return False  # arc, line, freeform


def sport_fit_score(expr: dict[str, Any], profile: dict[str, Any]) -> float:
    closed = expr_is_closed(expr)
    if profile["prefers_loop"] and closed:
        score = 0.9
    elif not profile["prefers_loop"] and not closed:
        score = 0.85
    elif profile["prefers_loop"] and not closed:
        score = 0.4
    else:
        score = 0.55
    if expr["kind"] == "freeform":
        score = min(1, score + 0.1)
    return score


def _loop_points(radius: float, eccentricity: float, n: int) -> list[Point]:
    ry = radius * (1 - eccentricity)
    return [(0.5 + radius * math.cos(i / n * TAU), 0.5 + ry * math.sin(i / n * TAU)) for i in range(n)]


def _arc_points(start: float, end: float, radius: float) -> list[Point]:
    span = end - start
    n = max(3, round(abs(span) / TAU * 24))
    return [(0.5 + radius * math.cos(start + span * i / n),
             0.5 + radius * math.sin(start + span * i / n)) for i in range(n + 1)]


def _line_points(angle: float, length: float) -> list[Point]:
    return [(0.5, 0.5), (0.5 + length / 2 * math.cos(angle), 0.5 + length / 2 * math.sin(angle))]


def _rotate(pts: list[Point], rad: float) -> list[Point]:
    c, s = math.cos(rad), math.sin(rad)
    return [(0.5 + (x - 0.5) * c - (y - 0.5) * s, 0.5 + (x - 0.5) * s + (y - 0.5) * c) for x, y in pts]


def _scale(pts: list[Point], f: float) -> list[Point]:
    return [(0.5 + (x - 0.5) * f, 0.5 + (y - 0.5) * f) for x, y in pts]


def _flip_x(pts: list[Point]) -> list[Point]:
    return [(1 - x, y) for x, y in pts]


def _concat(parts: list[list[Point]]) -> list[Point]:
    if not parts:
        return []
    out = list(parts[0])
    for part in parts[1:]:
        if not part:
            continue
        drop = bool(out) and out[-1] == part[0]
        out.extend(part[1:] if drop else part)
    return out


def compile_expr(expr: dict[str, Any]) -> list[Point]:
    kind = expr["kind"]
    if kind == "loop":
        return _loop_points(expr["radius"], expr["eccentricity"], max(8, expr["points"]))
    if kind == "arc":
        return _arc_points(expr["startAngle"], expr["endAngle"], expr["radius"])
    if kind == "line":
        return _line_points(expr["angle"], expr["length"])
    if kind == "freeform":
        return [(float(p["x"]), float(p["y"])) for p in expr["points"]]
    if kind == "repeat":
        child = compile_expr(expr["child"])
        return _concat([_rotate(child, expr["rotateBy"] * i) for i in range(expr["times"])])
    if kind == "compose":
        return _concat([compile_expr(p) for p in expr["parts"]])
    if kind == "transform":
        pts = compile_expr(expr["child"])
        if expr.get("rotate") is not None:
            pts = _rotate(pts, expr["rotate"])
        if expr.get("scale") is not None:
            pts = _scale(pts, expr["scale"])
        if expr.get("flipX"):
            pts = _flip_x(pts)
        return pts
    return []


def compile_closed(expr: dict[str, Any]) -> list[Point]:
    pts = compile_expr(expr)
    if len(pts) < 2 or pts[0] == pts[-1]:
        return pts
    return pts + [pts[0]]


# ---------------------------------------------------------------- eval

def _dist(a: Point, b: Point) -> float:
    return math.hypot(a[0] - b[0], a[1] - b[1])


def path_length(pts: list[Point]) -> float:
    return sum(_dist(pts[i - 1], pts[i]) for i in range(1, len(pts)))


def is_closed(pts: list[Point], tol: float = 1e-3) -> bool:
    return len(pts) >= 3 and _dist(pts[0], pts[-1]) < tol


def polygon_area(pts: list[Point]) -> float:
    area = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] -
               pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    return abs(area) / 2


def _bounds(pts: list[Point]) -> tuple[float, float, float, float]:
    xs, ys = zip(*pts)
    return min(xs), min(ys), max(xs), max(ys)


def fill_ratio(pts: list[Point]) -> float:
    if len(pts) < 3:
        return 0.0
    min_x, min_y, max_x, max_y = _bounds(pts)
    box = max((max_x - min_x) * (max_y - min_y), EPS)
    return min(1, polygon_area(pts) / box)


def _cross(o: Point, a: Point, b: Point) -> float:
    return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])


def _segments_cross(a: Point, b: Point, c: Point, d: Point) -> bool:
    d1, d2, d3, d4 = _cross(c, d, a), _cross(c, d, b), _cross(a, b, c), _cross(a, b, d)
    return ((d1 > 0 > d2) or (d2 > 0 > d1)) and ((d3 > 0 > d4) or (d4 > 0 > d3))


def self_intersections(pts: list[Point]) -> int:
    n = len(pts)
    if n < 4:
        return 0
    count = 0
    for i in range(n - 1):
        for j in range(i + 2, n - 1):
            if i == 0 and j == n - 1:
                continue
            if _segments_cross(pts[i], pts[i + 1], pts[j], pts[j + 1]):
                count += 1
    return count


def symmetry_score(pts: list[Point]) -> float:
    if len(pts) < 2:
        return 1.0
    min_x, _, max_x, _ = _bounds(pts)
    mid = (min_x + max_x) / 2
    span = max(max_x - min_x, EPS)
    err = 0.0
    for x, y in pts:
        mirror = 2 * mid - x
        err += min(math.hypot(q[0] - mirror, q[1] - y) for q in pts)
    return max(0, 1 - (err / len(pts)) / (span / 2))


def turn_complexity(pts: list[Point]) -> float:
    if len(pts) < 3:
        return 0.0
    sharp = 0
    for i in range(1, len(pts) - 1):
        a, b, c = pts[i - 1], pts[i], pts[i + 1]
        v1 = (b[0] - a[0], b[1] - a[1])
        v2 = (c[0] - b[0], c[1] - b[1])
        m1, m2 = math.hypot(*v1), math.hypot(*v2)
        if m1 < EPS or m2 < EPS:
            continue
        cos = max(-1, min(1, (v1[0] * v2[0] + v1[1] * v2[1]) / (m1 * m2)))
        if math.acos(cos) > math.pi / 4:
            sharp += 1
    length = path_length(pts) or 1
    return min(1, sharp / (length * 4))


def _round2(n: float) -> float:
    return round(n, 2)


def score_shape(pts: list[Point]) -> dict[str, Any]:
    closed = is_closed(pts)
    crossings = self_intersections(pts)
    fill = fill_ratio(pts)
    symmetry = symmetry_score(pts)
    turns = turn_complexity(pts)
    penalty = min(1.0, crossings * 0.35)
    quality = max(0.0, min(1.0, 0.3 * fill + 0.25 * symmetry + 0.2 * (1 - turns) +
                           (0.1 if closed else 0) - penalty))
    return {
        "quality": _round2(quality), "closed": closed,
        "selfIntersections": crossings, "fillRatio": _round2(fill),
        "symmetry": _round2(symmetry), "turnComplexity": _round2(turns),
    }


# ---------------------------------------------------------------- generation

def _imul(a: int, b: int) -> int:
    product = (a & 0xFFFFFFFF) * (b & 0xFFFFFFFF)
    low = product & 0xFFFFFFFF
    return low - 0x100000000 if low >= 0x80000000 else low


def make_rng(seed: int) -> Callable[[], float]:
    state = seed

    def next_value() -> float:
        nonlocal state
        state = (state + 0x6D2B79F5) & 0xFFFFFFFF
        t = _imul(state ^ (state >> 15), 1 | state)
        u = t & 0xFFFFFFFF  # JS `>>>` treats the operand as unsigned 32-bit
        t = (t + _imul(u ^ (u >> 7), 61 | t)) ^ t
        u = t & 0xFFFFFFFF
        return (u ^ (u >> 14)) / 4294967296

    return next_value


def _ri(rng, lo, hi) -> int:
    return int(rng() * (hi - lo + 1)) + lo


def _rf(rng, lo, hi) -> float:
    return rng() * (hi - lo) + lo


def generate_candidate(rng, prefers_loop: bool) -> dict[str, Any]:
    roll = rng()
    if prefers_loop:
        if roll < 0.7:
            return {"kind": "loop", "radius": _rf(rng, 0.3, 0.5),
                    "eccentricity": _rf(rng, 0.6, 1.2), "points": _ri(rng, 10, 24)}
        if roll < 0.85:
            return {"kind": "repeat", "child": {
                "kind": "loop", "radius": _rf(rng, 0.2, 0.35),
                "eccentricity": _rf(rng, 0.7, 1), "points": _ri(rng, 8, 14)},
                "times": _ri(rng, 2, 3), "rotateBy": _rf(rng, 0.4, 1.1)}
        return {"kind": "compose", "parts": [
            {"kind": "loop", "radius": _rf(rng, 0.15, 0.3),
             "eccentricity": _rf(rng, 0.7, 1.1), "points": _ri(rng, 8, 14)}
            for _ in range(_ri(rng, 2, 3))]}
    if roll < 0.6:
        start = _rf(rng, 0, math.pi)
        return {"kind": "arc", "startAngle": start,
                "endAngle": start + _rf(rng, 1.2, 2.5), "radius": _rf(rng, 0.3, 0.5)}
    if roll < 0.8:
        return {"kind": "line", "angle": _rf(rng, 0, math.pi * 2), "length": _rf(rng, 0.3, 0.6)}
    return {"kind": "compose", "parts": [
        {"kind": "arc", "startAngle": (s := _rf(rng, 0, math.pi)),
         "endAngle": s + _rf(rng, 0.8, 2), "radius": _rf(rng, 0.2, 0.4)}
        for _ in range(_ri(rng, 2, 3))]}


def generate_for_sport(sport: str, count: int = 3, seed: int = 1) -> list[dict[str, Any]]:
    profile = SPORT_PROFILES[sport]
    rng = make_rng(seed)
    candidates = []
    for i in range(count * 4):
        expr = generate_candidate(rng, profile["prefers_loop"])
        shape = score_shape(compile_expr(expr))
        fit = sport_fit_score(expr, profile)
        candidates.append({
            "expr": expr, "score": 0.5 * shape["quality"] + 0.5 * fit,
            "sportFit": fit, "shape": shape,
            "label": GHOST_NAMES[(seed + i) % len(GHOST_NAMES)],
        })
    candidates.sort(key=lambda c: c["score"], reverse=True)
    return candidates[:count]


def fit_expr_to_route(expr: dict[str, Any], bbox: BBox,
                      name: str, emoji: str, slug: str) -> dict[str, Any]:
    coords = [normalized_to_lnglat(p, bbox) for p in compile_expr(expr)]
    score = score_shape(compile_expr(expr))
    meters = path_length_meters(coords)
    return {
        "idea": {"name": name, "emoji": emoji, "category": "creature",
                 "controlPoints": [list(p) for p in coords], "neighborhoodSlug": slug},
        "coordinates": [list(p) for p in coords],
        "bbox": list(bbox),
        "distanceMeters": meters,
        "grading": {
            "distanceKm": meters / 1000,
            "durationMinutes": round(meters / 1000 * 12),
            "targetDistanceKm": None,
            "bestEffort": False,
            "repeatRatio": score["turnComplexity"],
            "isLoop": is_closed(compile_expr(expr)),
            "shapeIsClosed": expr_is_closed(expr),
        },
    }


# ---------------------------------------------------------------- grading

def grade_route(*, is_loop: bool, shape_is_closed: bool, distance_km: float,
                target_km: float | None, best_effort: bool,
                repeat_ratio: float) -> dict[str, Any]:
    if not shape_is_closed:
        loop = {"label": "Point to point", "tone": "neutral"}
    else:
        loop = ({"label": "Loop ✓", "tone": "good"} if is_loop
                else {"label": "Loop ✗", "tone": "bad"})

    if target_km is None:
        distance = {"label": f"{distance_km:.1f} km", "tone": "neutral"}
    elif not best_effort and abs(distance_km - target_km) < 0.05:
        distance = {"label": f"{target_km:.1f} km target ✓", "tone": "good"}
    else:
        delta = distance_km - target_km
        sign = "+" if delta >= 0 else "−"
        distance = {"label": f"{sign}{abs(delta):.1f} km off target", "tone": "warn"}

    pct = f"{round(repeat_ratio * 100)}% overlap"
    repeat = ({"label": pct, "tone": "good"} if repeat_ratio <= 0.25 else
              {"label": pct, "tone": "warn"} if repeat_ratio <= 0.4 else
              {"label": pct, "tone": "bad"})
    return {"loop": loop, "distance": distance, "repeat": repeat}


# ---------------------------------------------------------------- network

def _fetch_json(url: str, headers: dict[str, str] | None = None) -> Any:
    request = urllib.request.Request(url, headers=headers or {})
    with urllib.request.urlopen(request, timeout=15) as response:
        return json.loads(response.read().decode("utf-8"))


def osrm_snap(points: list[LngLat], sport: str) -> list[LngLat]:
    """Snap control points to real streets; raises on failure so callers can
    keep the fitted geometry. Waypoints are chunked at 25 per request."""
    if len(points) < 2:
        raise ValueError("need at least two control points")
    path = "routed-bike" if sport == "cycling" else "routed-foot"
    profile = "bike" if sport == "cycling" else "foot"
    legs: list[list[LngLat]] = []
    for i in range(0, len(points) - 1, MAX_WAYPOINTS - 1):
        chunk = points[i:min(i + MAX_WAYPOINTS, len(points))]
        coords = ";".join(f"{lng},{lat}" for lng, lat in chunk)
        url = f"{OSRM_BASE}/{path}/route/v1/{profile}/{coords}?overview=full&geometries=geojson"
        data = _fetch_json(url)
        routes = data.get("routes") or []
        line = routes[0].get("geometry", {}).get("coordinates") if routes else None
        if data.get("code") != "Ok" or not line:
            raise ValueError(f"unroutable segment at index {i}")
        legs.append([(float(c[0]), float(c[1])) for c in line])
    joined: list[LngLat] = []
    for i, leg in enumerate(legs):
        joined.extend(leg if i == 0 else leg[1:])
    return joined


def nominatim_search(query: str, limit: int = 1) -> dict[str, Any] | None:
    url = ("https://nominatim.openstreetmap.org/search?q=" +
           urllib.parse.quote(query) + f"&format=jsonv2&limit={limit}&addressdetails=1")
    hits = _fetch_json(url, {"Accept-Language": "en", "User-Agent": "ghost-tracks-backend/0.1"})
    if not hits:
        return None
    hit = hits[0]
    box = hit.get("boundingbox")
    if not box or len(box) != 4:
        return None
    south, north, west, east = (float(v) for v in box)
    return {
        "center": (float(hit["lon"]), float(hit["lat"])),
        "bbox": clamp_bbox_span_km((west, south, east, north), 5),
        "label": hit.get("name") or hit.get("display_name", "").split(",")[0].strip(),
    }
