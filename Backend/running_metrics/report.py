"""Shared report helpers for metric modules and pipeline output."""

from __future__ import annotations

from typing import Any

from running_metrics.config import MIN_VALID_FRAME_RATIO, MVP_WARNING
from running_metrics.landmark_schema import frame_landmark


def classify_risk(value: float, low: float, moderate: float) -> str:
    """Classify a metric value into low, moderate, or high risk."""
    if value < low:
        return "low"
    if value < moderate:
        return "moderate"
    return "high"


def quality_for_frames(payload: dict[str, Any], required_landmarks: list[str]) -> dict[str, Any]:
    """Compute simple frame quality for required landmarks."""
    frames = payload.get("frames", [])
    valid = 0
    confidences: list[float] = []
    for frame in frames:
        landmarks = [frame_landmark(frame, name) for name in required_landmarks]
        if all(point is not None and point.get("visibility", 1.0) >= 0.5 for point in landmarks):
            valid += 1
            confidences.append(min(float(point.get("visibility", 1.0)) for point in landmarks if point is not None))
    total = len(frames)
    ratio = valid / total if total else 0.0
    return {
        "valid_frame_count": valid,
        "total_frame_count": total,
        "valid_frame_ratio": ratio,
        "confidence": (sum(confidences) / len(confidences) * ratio) if confidences else 0.0,
        "warnings": [] if ratio >= MIN_VALID_FRAME_RATIO else ["Not enough valid landmarks for this metric."],
    }


def insufficient_metric(
    metric: str,
    view: str,
    quality: dict[str, Any],
    thresholds: dict[str, float],
    events: dict[str, Any] | None = None,
) -> dict[str, Any]:
    """Build a metric report for insufficient landmark data."""
    report = {
        "metric": metric,
        "view": view,
        "status": "insufficient_data",
        "value": None,
        "risk_level": None,
        "thresholds": thresholds,
        "message": "Not enough valid landmarks for this metric.",
        "quality": quality,
        "warnings": ["Not enough valid landmarks for this metric.", MVP_WARNING],
    }
    if events is not None:
        report["events"] = events
    return report
