"""Shared landmark signal helpers."""

from __future__ import annotations

from statistics import median
from typing import Any

from running_metrics.config import MIN_VISIBILITY


def valid_landmark(point: dict[str, float] | None) -> bool:
    """Return whether a landmark has coordinates and enough visibility."""
    return point is not None and point.get("visibility", 1.0) >= MIN_VISIBILITY and "x" in point and "y" in point


def visible_body_height(payload: dict[str, Any]) -> float:
    """Estimate visible body height in normalized image coordinates."""
    heights: list[float] = []
    for frame in payload.get("frames", []):
        ys = [float(point["y"]) for point in frame.get("landmarks", []) if valid_landmark(point)]
        if ys:
            heights.append(max(ys) - min(ys))
    return max(median(heights), 0.2) if heights else 0.5
