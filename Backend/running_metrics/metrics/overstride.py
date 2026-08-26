"""Overstride metric for side-view landmark JSON."""

from __future__ import annotations

from typing import Any

from running_metrics.config import OVERSTRIDE_HIGH, OVERSTRIDE_LOW, OVERSTRIDE_MODERATE
from running_metrics.gait_events import detect_foot_strike_frames
from running_metrics.geometry import distance_2d, safe_mean
from running_metrics.landmark_schema import frame_landmark
from running_metrics.report import classify_risk, insufficient_metric, quality_for_frames
from running_metrics.side_view import choose_side_leg, normalize_direction


def compute_overstride(payload: dict[str, Any], side_leg: str | None = None, running_direction: str | None = None) -> dict[str, Any]:
    """Compute normalized overstride from side-view landmarks."""
    side = choose_side_leg(payload, side_leg)
    required = [f"{side}_hip", f"{side}_knee", f"{side}_ankle"]
    thresholds = {"low": OVERSTRIDE_LOW, "moderate": OVERSTRIDE_MODERATE, "high": OVERSTRIDE_HIGH}
    quality = quality_for_frames(payload, required)
    if quality["valid_frame_ratio"] < 0.6:
        return insufficient_metric("overstride", "side", quality, thresholds)

    direction = normalize_direction(running_direction)
    forward_sign = 1 if direction == "left_to_right" else -1
    candidate_frames = detect_foot_strike_frames(payload, side) or list(range(len(payload.get("frames", []))))
    ratios: list[float] = []
    for frame_index in candidate_frames:
        frame = payload["frames"][frame_index]
        hip = frame_landmark(frame, f"{side}_hip")
        knee = frame_landmark(frame, f"{side}_knee")
        ankle = frame_landmark(frame, f"{side}_ankle")
        hip_knee = distance_2d(hip, knee)
        knee_ankle = distance_2d(knee, ankle)
        if hip is None or ankle is None or not hip_knee or not knee_ankle:
            continue
        leg_length = hip_knee + knee_ankle
        signed_dx = forward_sign * (float(ankle["x"]) - float(hip["x"]))
        ratios.append(signed_dx / leg_length)

    if not ratios:
        return insufficient_metric("overstride", "side", quality, thresholds)

    mean_value = safe_mean(ratios) or 0.0
    max_value = max(ratios)
    risk = classify_risk(max_value, OVERSTRIDE_LOW, OVERSTRIDE_MODERATE)
    messages = {
        "low": "Overstride is within the MVP expected range.",
        "moderate": "Possible overstride detected. Foot appears moderately in front of the hip.",
        "high": "Possible overstride detected. Foot appears to land too far in front of the hip.",
    }
    return {
        "metric": "overstride",
        "view": "side",
        "status": "ok",
        "value": {
            "mean_normalized_overstride": mean_value,
            "max_normalized_overstride": max_value,
            "analyzed_leg": side,
            "foot_strike_frame_count": len(candidate_frames),
        },
        "risk_level": risk,
        "thresholds": thresholds,
        "message": messages[risk],
        "quality": quality,
        "warnings": ["Synthetic demo thresholds are non-clinical and require independent validation."],
    }
