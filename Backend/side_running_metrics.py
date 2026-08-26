"""Public demo adapter for the side-view geometry algorithms.

The calculation modules under ``Backend/running_metrics`` produce measurements
that this adapter translates into a status-aware public API envelope.

Each measurement remains ``ok`` or ``insufficient_data``.  The public demo
form-score module classifies available values separately and keeps
missing measurements unavailable rather than converting them to zero.
"""

from __future__ import annotations

from statistics import median
from typing import Any

from running_metrics.gait.stance_detection import build_foot_motion
from running_metrics.gait_events import detect_foot_strike_frames
from running_metrics.metrics.cadence import compute_cadence
from running_metrics.metrics.knee_flexion import compute_knee_flexion
from running_metrics.metrics.overstride import compute_overstride
from running_metrics.metrics.trunk_forward_lean import compute_trunk_forward_lean
from running_metrics.metrics.vertical_oscillation import compute_vertical_oscillation
from running_metrics.preprocessing import clean_landmark_payload
from running_metrics.report import quality_for_frames
from running_metrics.side_view import (
    resolve_running_direction,
    select_near_leg,
)
from side_view_scoring import apply_side_metric_assessments


ALGORITHM_VERSION = "public-demo-v1"
CONTRACT_VERSION = "public-demo-v1"
MIN_DIRECTION_FOOT_VELOCITY_SAMPLES = 3
MIN_DIRECTION_FOOT_VELOCITY_MAGNITUDE = 1e-4
DEFERRED_SCORING_WARNINGS = {
    "Synthetic demo thresholds are non-clinical and require independent validation.",
}


def _percentile(values: list[float], quantile: float) -> float | None:
    if not values:
        return None
    ordered = sorted(values)
    index = min(
        max(round((len(ordered) - 1) * quantile), 0),
        len(ordered) - 1,
    )
    return ordered[index]


def _foot_motion_direction(
    payload: dict[str, Any],
    side: str,
) -> dict[str, Any]:
    """Infer travel direction as the opposite of treadmill support motion."""
    signal = build_foot_motion(payload, side)
    y_values = [
        float(item["y"])
        for item in signal
        if item.get("valid") and item.get("y") is not None
    ]
    low_threshold = _percentile(y_values, 0.65)
    if low_threshold is None:
        return {
            "direction": None,
            "uncertain": True,
            "source": "foot_motion_unavailable",
            "support_velocity_sample_count": 0,
            "median_support_vx": None,
        }

    support_velocities = [
        float(item["vx"])
        for item in signal
        if item.get("valid")
        and item.get("y") is not None
        and float(item["y"]) >= low_threshold
        and item.get("vx") is not None
    ]
    if len(support_velocities) < MIN_DIRECTION_FOOT_VELOCITY_SAMPLES:
        return {
            "direction": None,
            "uncertain": True,
            "source": "foot_motion_too_few_samples",
            "support_velocity_sample_count": len(support_velocities),
            "median_support_vx": (
                median(support_velocities) if support_velocities else None
            ),
        }

    median_support_vx = median(support_velocities)
    if abs(median_support_vx) < MIN_DIRECTION_FOOT_VELOCITY_MAGNITUDE:
        return {
            "direction": None,
            "uncertain": True,
            "source": "foot_motion_too_small",
            "support_velocity_sample_count": len(support_velocities),
            "median_support_vx": median_support_vx,
        }

    # A treadmill support foot moves opposite the direction the runner faces.
    direction = "right_to_left" if median_support_vx > 0 else "left_to_right"
    return {
        "direction": direction,
        "uncertain": False,
        "source": "median_low_foot_horizontal_velocity",
        "support_velocity_sample_count": len(support_velocities),
        "median_support_vx": median_support_vx,
    }


def resolve_verified_running_direction(
    payload: dict[str, Any],
    near_side: str,
    running_direction: str | None = None,
) -> dict[str, Any]:
    """Require pose-facing and support-motion direction evidence to agree."""
    if running_direction is not None:
        selected = resolve_running_direction(payload, running_direction)
        return {
            "direction": selected["direction"],
            "uncertain": False,
            "reason": "manual capture view selection",
            "pose": selected,
            "foot_motion": None,
        }

    pose_direction = resolve_running_direction(payload)
    foot_direction = _foot_motion_direction(payload, near_side)
    reasons: list[str] = []
    if pose_direction.get("uncertain"):
        reasons.append("pose-facing direction is uncertain")
    if foot_direction.get("uncertain"):
        reasons.append("foot-motion direction is uncertain")
    if (
        not pose_direction.get("uncertain")
        and not foot_direction.get("uncertain")
        and pose_direction.get("direction") != foot_direction.get("direction")
    ):
        reasons.append("pose-facing and foot-motion directions disagree")

    direction = (
        None
        if reasons
        else str(pose_direction["direction"])
    )
    return {
        "direction": direction,
        "uncertain": bool(reasons),
        "reason": "; ".join(reasons) if reasons else "pose and foot motion agree",
        "pose": pose_direction,
        "foot_motion": foot_direction,
    }


def _quality_confidence(result: dict[str, Any]) -> float:
    quality = result.get("quality")
    if not isinstance(quality, dict):
        return 0.0
    confidence = quality.get("confidence")
    return float(confidence) if isinstance(confidence, (int, float)) else 0.0


def _warnings(result: dict[str, Any], extra: list[str] | None = None) -> list[str]:
    selected = [
        str(item)
        for item in result.get("warnings", [])
        if isinstance(item, str)
        and item not in DEFERRED_SCORING_WARNINGS
    ]
    for item in extra or []:
        if item not in selected:
            selected.append(item)
    return selected


def _metric_envelope(
    result: dict[str, Any],
    *,
    value_key: str,
    unit: str,
    confidence: float | None = None,
    diagnostics: dict[str, Any] | None = None,
    extra_warnings: list[str] | None = None,
) -> dict[str, Any]:
    value_map = result.get("value")
    value = (
        value_map.get(value_key)
        if isinstance(value_map, dict)
        else None
    )
    is_ok = result.get("status") == "ok" and isinstance(value, (int, float))
    source_diagnostics = {
        "quality": result.get("quality", {}),
        "events": result.get("events", {}),
        "source_value": value_map if isinstance(value_map, dict) else None,
    }
    if diagnostics:
        source_diagnostics.update(diagnostics)
    return {
        "status": "ok" if is_ok else "insufficient_data",
        "value": float(value) if is_ok else None,
        "unit": unit,
        "confidence": max(
            0.0,
            min(
                1.0,
                float(
                    _quality_confidence(result)
                    if confidence is None
                    else confidence
                ),
            ),
        ),
        "warnings": _warnings(result, extra_warnings),
        "diagnostics": source_diagnostics,
        "algorithm_version": ALGORITHM_VERSION,
    }


def _insufficient_envelope(
    *,
    unit: str,
    warning: str,
    diagnostics: dict[str, Any],
    confidence: float = 0.0,
) -> dict[str, Any]:
    return {
        "status": "insufficient_data",
        "value": None,
        "unit": unit,
        "confidence": max(0.0, min(1.0, float(confidence))),
        "warnings": [warning],
        "diagnostics": diagnostics,
        "algorithm_version": ALGORITHM_VERSION,
    }


def analyze_side_landmarks(
    payload: dict[str, Any],
    *,
    preprocess: bool = True,
    running_direction: str | None = None,
) -> dict[str, Any]:
    """Return the public demo envelope for the five side-view metrics."""
    cleaned = clean_landmark_payload(payload) if preprocess else payload
    near_leg = select_near_leg(cleaned)
    near_side = str(near_leg["side"])
    direction = resolve_verified_running_direction(
        cleaned,
        near_side,
        running_direction,
    )

    near_leg_warning = (
        ["Camera-near leg selection is uncertain."]
        if near_leg.get("uncertain")
        else []
    )

    knee_result = compute_knee_flexion(cleaned, side_leg=near_side)
    knee_confidence = _quality_confidence(knee_result)
    knee_sequence_confidence = (
        knee_result.get("value", {}).get("knee_flexion_sequence_confidence")
        if isinstance(knee_result.get("value"), dict)
        else None
    )
    knee_confidence_factor = {
        "high": 1.0,
        "moderate": 0.8,
        "low": 0.5,
    }.get(str(knee_sequence_confidence), 1.0)
    knee = _metric_envelope(
        knee_result,
        value_key="mean_knee_flexion_deg",
        unit="degree",
        confidence=knee_confidence * knee_confidence_factor,
        diagnostics={"near_leg_selection": near_leg},
        extra_warnings=near_leg_warning,
    )

    cadence_result = compute_cadence(cleaned, side_leg=near_side)
    cadence_value = cadence_result.get("value")
    cadence_sequence_confidence = (
        cadence_value.get("cadence_sequence_confidence")
        if isinstance(cadence_value, dict)
        else None
    )
    cadence = _metric_envelope(
        cadence_result,
        value_key="estimated_cadence_spm",
        unit="spm",
        confidence=(
            float(cadence_sequence_confidence)
            if isinstance(cadence_sequence_confidence, (int, float))
            else _quality_confidence(cadence_result)
        ),
        diagnostics={"near_leg_selection": near_leg},
    )

    vertical_result = compute_vertical_oscillation(cleaned)
    vertical = _metric_envelope(
        vertical_result,
        value_key="normalized_vertical_oscillation",
        unit="normalized_score",
    )

    direction_diagnostics = {
        "near_leg_selection": near_leg,
        "running_direction": direction,
    }
    if direction["uncertain"]:
        direction_warning = (
            "Running direction could not be verified from pose and foot motion."
        )
        trunk = _insufficient_envelope(
            unit="degree",
            warning=direction_warning,
            diagnostics=direction_diagnostics,
        )
        overstride = _insufficient_envelope(
            unit="normalized_score",
            warning=direction_warning,
            diagnostics=direction_diagnostics,
        )
    else:
        running_direction = str(direction["direction"])
        trunk_result = compute_trunk_forward_lean(
            cleaned,
            running_direction=running_direction,
            side_leg=near_side,
        )
        trunk = _metric_envelope(
            trunk_result,
            value_key="forward_trunk_lean_deg",
            unit="degree",
            diagnostics=direction_diagnostics,
            extra_warnings=near_leg_warning,
        )

        foot_strikes = detect_foot_strike_frames(cleaned, near_side)
        if not foot_strikes:
            overstride_quality = quality_for_frames(
                cleaned,
                [
                    f"{near_side}_hip",
                    f"{near_side}_knee",
                    f"{near_side}_ankle",
                ],
            )
            overstride = _insufficient_envelope(
                unit="normalized_score",
                warning=(
                    "No reliable heel-Y foot-strike cluster was available; "
                    "all-frame fallback is disabled."
                ),
                confidence=float(overstride_quality.get("confidence", 0.0)),
                diagnostics={
                    **direction_diagnostics,
                    "quality": overstride_quality,
                    "foot_strike_frames": [],
                },
            )
        else:
            overstride_result = compute_overstride(
                cleaned,
                side_leg=near_side,
                running_direction=running_direction,
            )
            overstride = _metric_envelope(
                overstride_result,
                value_key="max_normalized_overstride",
                unit="normalized_score",
                diagnostics={
                    **direction_diagnostics,
                    "foot_strike_frames": foot_strikes,
                },
                extra_warnings=near_leg_warning,
            )

    metric_entries = (
        ("膝關節屈曲度", "Knee Flexion", knee),
        ("軀幹前傾角度", "Trunk Forward Lean Angle", trunk),
        ("步頻", "Cadence", cadence),
        ("過度跨步", "Overstride", overstride),
        ("垂直振幅", "Vertical Oscillation", vertical),
    )
    metrics = {}
    for name_zh, name_en, metric in metric_entries:
        metric["name_zh"] = name_zh
        metric["name_en"] = name_en
        metrics[name_zh] = metric

    form_score = apply_side_metric_assessments(metrics)
    return {
        "schema_version": CONTRACT_VERSION,
        "algorithm_version": ALGORITHM_VERSION,
        "running_direction": direction,
        "metrics": metrics,
        "form_score": form_score,
    }
