"""Geometry helpers that tolerate missing or low-visibility landmarks."""

from __future__ import annotations

import math
from statistics import mean, pstdev
from typing import Iterable, Mapping

from running_metrics.config import MIN_VISIBILITY

Point = Mapping[str, float] | None


def _valid_point(point: Point) -> bool:
    if point is None:
        return False
    if "x" not in point or "y" not in point:
        return False
    return point.get("visibility", 1.0) >= MIN_VISIBILITY


def distance_2d(p1: Point, p2: Point) -> float | None:
    """Return Euclidean distance in normalized image coordinates."""
    if not _valid_point(p1) or not _valid_point(p2):
        return None
    return math.hypot(float(p2["x"]) - float(p1["x"]), float(p2["y"]) - float(p1["y"]))


def midpoint_2d(p1: Point, p2: Point) -> dict[str, float] | None:
    """Return the midpoint of two visible landmarks."""
    if not _valid_point(p1) or not _valid_point(p2):
        return None
    visibility = min(float(p1.get("visibility", 1.0)), float(p2.get("visibility", 1.0)))
    return {"x": (float(p1["x"]) + float(p2["x"])) / 2, "y": (float(p1["y"]) + float(p2["y"])) / 2, "visibility": visibility}


def angle_between_points(
    a: Point,
    b: Point,
    c: Point,
    *,
    x_scale: float = 1.0,
    y_scale: float = 1.0,
) -> float | None:
    """Return angle ABC in degrees after applying coordinate-axis scales."""
    if not _valid_point(a) or not _valid_point(b) or not _valid_point(c):
        return None
    bax = (float(a["x"]) - float(b["x"])) * x_scale
    bay = (float(a["y"]) - float(b["y"])) * y_scale
    bcx = (float(c["x"]) - float(b["x"])) * x_scale
    bcy = (float(c["y"]) - float(b["y"])) * y_scale
    denom = math.hypot(bax, bay) * math.hypot(bcx, bcy)
    if denom == 0:
        return None
    cos_value = max(-1.0, min(1.0, (bax * bcx + bay * bcy) / denom))
    return math.degrees(math.acos(cos_value))


def line_angle_degrees(p1: Point, p2: Point) -> float | None:
    """Return the line angle from p1 to p2 relative to horizontal."""
    if not _valid_point(p1) or not _valid_point(p2):
        return None
    return math.degrees(math.atan2(float(p2["y"]) - float(p1["y"]), float(p2["x"]) - float(p1["x"])))


def angle_from_horizontal(p1: Point, p2: Point) -> float | None:
    """Return the absolute angle from the horizontal axis."""
    angle = line_angle_degrees(p1, p2)
    return None if angle is None else abs(angle)


def angle_from_vertical(p1: Point, p2: Point) -> float | None:
    """Return the absolute angle from the vertical axis."""
    angle = line_angle_degrees(p1, p2)
    if angle is None:
        return None
    return abs(90.0 - abs(angle))


def normalize_by_segment_length(value: float, p1: Point, p2: Point) -> float | None:
    """Normalize a scalar by the 2D distance between two landmarks."""
    segment_length = distance_2d(p1, p2)
    if not segment_length:
        return None
    return value / segment_length


def safe_mean(values: Iterable[float | None]) -> float | None:
    """Return the mean of non-missing values, or None if empty."""
    clean = [float(v) for v in values if v is not None]
    return mean(clean) if clean else None


def safe_std(values: Iterable[float | None]) -> float | None:
    """Return population standard deviation of non-missing values."""
    clean = [float(v) for v in values if v is not None]
    return pstdev(clean) if clean else None
