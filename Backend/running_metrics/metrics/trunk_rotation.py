"""Trunk rotation proxy metric for rear-view landmark JSON."""

from __future__ import annotations

from typing import Any

from running_metrics.config import (
    TRUNK_ROTATION_HIGH_DEG,
    TRUNK_ROTATION_LOW_DEG,
    TRUNK_ROTATION_MODERATE_DEG,
    TRUNK_ROTATION_SCORING_PERCENTILE,
)
from running_metrics.geometry import angle_from_horizontal, safe_mean, safe_std
from running_metrics.landmark_schema import frame_landmark
from running_metrics.report import classify_risk, insufficient_metric, quality_for_frames


def _percentile(values: list[float], percentile: float) -> float | None:
    """Return a linear-interpolated percentile for non-empty values."""
    if not values:
        return None
    ordered = sorted(values)
    if len(ordered) == 1:
        return ordered[0]
    rank = (percentile / 100.0) * (len(ordered) - 1)
    lower_index = int(rank)
    upper_index = min(lower_index + 1, len(ordered) - 1)
    fraction = rank - lower_index
    return ordered[lower_index] + (ordered[upper_index] - ordered[lower_index]) * fraction


def compute_trunk_rotation(payload: dict[str, Any]) -> dict[str, Any]:
    """Compute a 2D rear-view shoulder-to-hip line proxy, not true 3D rotation."""
    required = ["left_shoulder", "right_shoulder", "left_hip", "right_hip"]
    thresholds = {
        "low_deg": TRUNK_ROTATION_LOW_DEG,
        "moderate_deg": TRUNK_ROTATION_MODERATE_DEG,
        "high_deg": TRUNK_ROTATION_HIGH_DEG,
        "scoring_method": "mean_with_peak_warning",
        "peak_warning_deg": TRUNK_ROTATION_HIGH_DEG,
        "diagnostic_percentile": TRUNK_ROTATION_SCORING_PERCENTILE,
    }
    quality = quality_for_frames(payload, required)
    if quality["valid_frame_ratio"] < 0.6:
        return insufficient_metric("trunk_rotation", "rear", quality, thresholds)

    proxies: list[float] = []
    shoulder_angles: list[float] = []
    hip_angles: list[float] = []
    for frame in payload.get("frames", []):
        left_shoulder = frame_landmark(frame, "left_shoulder")
        right_shoulder = frame_landmark(frame, "right_shoulder")
        left_hip = frame_landmark(frame, "left_hip")
        right_hip = frame_landmark(frame, "right_hip")
        shoulder_angle = angle_from_horizontal(left_shoulder, right_shoulder)
        hip_angle = angle_from_horizontal(left_hip, right_hip)
        if shoulder_angle is None or hip_angle is None:
            continue
        shoulder_angles.append(shoulder_angle)
        hip_angles.append(hip_angle)
        proxies.append(abs(shoulder_angle - hip_angle))

    if not proxies:
        return insufficient_metric("trunk_rotation", "rear", quality, thresholds)

    mean_proxy = safe_mean(proxies) or 0.0
    p90_proxy = _percentile(proxies, TRUNK_ROTATION_SCORING_PERCENTILE) or 0.0
    max_proxy = max(proxies)
    risk = classify_risk(mean_proxy, TRUNK_ROTATION_LOW_DEG, TRUNK_ROTATION_MODERATE_DEG)
    peak_warning = max_proxy >= TRUNK_ROTATION_HIGH_DEG and risk != "high"
    messages = {
        "low": "Trunk rotation proxy is low by mean scoring. This is a 2D rear-view proxy, not a true 3D axial rotation measurement.",
        "moderate": "Trunk rotation proxy is moderate by mean scoring. This is a 2D rear-view proxy, not a true 3D axial rotation measurement.",
        "high": "Trunk rotation proxy is high by mean scoring. This is a 2D rear-view proxy, not a true 3D axial rotation measurement.",
    }
    warnings = ["Synthetic demo thresholds are non-clinical and require independent validation."]
    if peak_warning:
        warnings.append("Peak trunk rotation proxy exceeded the high threshold in isolated frames; review overlay before treating it as sustained rotation.")

    return {
        "metric": "trunk_rotation",
        "view": "rear",
        "status": "ok",
        "value": {
            "mean_abs_trunk_rotation_proxy_deg": mean_proxy,
            "p90_abs_trunk_rotation_proxy_deg": p90_proxy,
            "max_abs_trunk_rotation_proxy_deg": max_proxy,
            "peak_warning": peak_warning,
            "scoring_method": "mean_abs_trunk_rotation_proxy_deg_with_peak_warning",
            "shoulder_angle_std_deg": safe_std(shoulder_angles),
            "hip_angle_std_deg": safe_std(hip_angles),
        },
        "risk_level": risk,
        "thresholds": thresholds,
        "message": messages[risk],
        "quality": quality,
        "warnings": warnings,
    }
