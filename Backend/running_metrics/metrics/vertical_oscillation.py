"""Vertical oscillation metric for side-view landmark JSON."""

from __future__ import annotations

from typing import Any

from running_metrics.config import VO_HIGH, VO_LOW, VO_MODERATE
from running_metrics.geometry import distance_2d, midpoint_2d
from running_metrics.landmark_schema import frame_landmark
from running_metrics.report import classify_risk, insufficient_metric, quality_for_frames


def compute_vertical_oscillation(payload: dict[str, Any]) -> dict[str, Any]:
    """Compute pelvis-center vertical range normalized by torso length."""
    required = ["left_hip", "right_hip"]
    thresholds = {"low": VO_LOW, "moderate": VO_MODERATE, "high": VO_HIGH}
    quality = quality_for_frames(payload, required)
    if quality["valid_frame_ratio"] < 0.6:
        return insufficient_metric("vertical_oscillation", "side", quality, thresholds)

    centers_y: list[float] = []
    reference_lengths: list[float] = []
    for frame in payload.get("frames", []):
        left_hip = frame_landmark(frame, "left_hip")
        right_hip = frame_landmark(frame, "right_hip")
        left_shoulder = frame_landmark(frame, "left_shoulder")
        right_shoulder = frame_landmark(frame, "right_shoulder")
        pelvis = midpoint_2d(left_hip, right_hip)
        shoulders = midpoint_2d(left_shoulder, right_shoulder)
        if pelvis is None:
            continue
        centers_y.append(float(pelvis["y"]))
        reference = distance_2d(shoulders, pelvis) if shoulders is not None else None
        if reference:
            reference_lengths.append(reference)

    if not centers_y or not reference_lengths:
        return insufficient_metric("vertical_oscillation", "side", quality, thresholds)

    vertical_range = max(centers_y) - min(centers_y)
    body_reference_length = sum(reference_lengths) / len(reference_lengths)
    normalized = vertical_range / body_reference_length if body_reference_length else 0.0
    risk = classify_risk(normalized, VO_LOW, VO_MODERATE)
    messages = {
        "low": "Vertical oscillation is within the MVP expected range.",
        "moderate": "Vertical oscillation is moderate in the MVP range.",
        "high": "Vertical oscillation is high in the MVP range.",
    }
    return {
        "metric": "vertical_oscillation",
        "view": "side",
        "status": "ok",
        "value": {
            "normalized_vertical_oscillation": normalized,
            "vertical_range_px_norm": vertical_range,
            "center_definition": "pelvis_center",
            "valid_cycle_count": None,
        },
        "risk_level": risk,
        "thresholds": thresholds,
        "message": messages[risk],
        "quality": quality,
        "warnings": ["Synthetic demo thresholds are non-clinical and require independent validation."],
    }
