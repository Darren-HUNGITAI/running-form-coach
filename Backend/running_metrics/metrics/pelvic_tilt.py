"""Pelvic tilt metric for rear-view landmark JSON."""

from __future__ import annotations

from typing import Any

from running_metrics.config import PELVIC_TILT_HIGH_DEG, PELVIC_TILT_LOW_DEG, PELVIC_TILT_MODERATE_DEG
from running_metrics.geometry import angle_from_horizontal, distance_2d, safe_mean
from running_metrics.landmark_schema import frame_landmark
from running_metrics.report import classify_risk, insufficient_metric, quality_for_frames


def compute_pelvic_tilt(payload: dict[str, Any]) -> dict[str, Any]:
    """Compute rear-view pelvic line tilt and normalized hip drop."""
    required = ["left_hip", "right_hip"]
    thresholds = {"low_deg": PELVIC_TILT_LOW_DEG, "moderate_deg": PELVIC_TILT_MODERATE_DEG, "high_deg": PELVIC_TILT_HIGH_DEG}
    quality = quality_for_frames(payload, required)
    if quality["valid_frame_ratio"] < 0.6:
        return insufficient_metric("pelvic_tilt", "rear", quality, thresholds)

    angles: list[float] = []
    drops: list[float] = []
    for frame in payload.get("frames", []):
        left_hip = frame_landmark(frame, "left_hip")
        right_hip = frame_landmark(frame, "right_hip")
        angle = angle_from_horizontal(left_hip, right_hip)
        hip_width = distance_2d(left_hip, right_hip)
        if angle is None or not hip_width or left_hip is None or right_hip is None:
            continue
        angles.append(abs(angle))
        drops.append(abs(float(left_hip["y"]) - float(right_hip["y"])) / hip_width)

    if not angles:
        return insufficient_metric("pelvic_tilt", "rear", quality, thresholds)

    mean_angle = safe_mean(angles) or 0.0
    max_angle = max(angles)
    risk = classify_risk(mean_angle, PELVIC_TILT_LOW_DEG, PELVIC_TILT_MODERATE_DEG)
    messages = {
        "low": "Pelvic tilt is within the MVP expected range.",
        "moderate": "Pelvic tilt appears moderate. Consider reviewing single-leg support stability.",
        "high": "Pelvic tilt appears high. Consider professional review of single-leg support stability.",
    }
    return {
        "metric": "pelvic_tilt",
        "view": "rear",
        "status": "ok",
        "value": {
            "mean_abs_pelvic_tilt_deg": mean_angle,
            "max_abs_pelvic_tilt_deg": max_angle,
            "mean_normalized_hip_drop": safe_mean(drops),
        },
        "risk_level": risk,
        "thresholds": thresholds,
        "message": messages[risk],
        "quality": quality,
        "warnings": ["Synthetic demo thresholds are non-clinical and require independent validation."],
    }
