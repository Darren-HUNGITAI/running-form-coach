"""Tibial inclination metric for side-view landmark JSON."""

from __future__ import annotations

import math
from typing import Any

from running_metrics.config import MIN_VISIBILITY, MVP_WARNING, TIBIAL_INCLINATION_HIGH_DEG, TIBIAL_INCLINATION_LOW_DEG, TIBIAL_INCLINATION_MODERATE_DEG
from running_metrics.gait_events import detect_initial_contact_frames
from running_metrics.geometry import safe_mean
from running_metrics.landmark_schema import frame_landmark
from running_metrics.report import classify_risk, insufficient_metric, quality_for_frames
from running_metrics.side_view import forward_sign, resolve_running_direction, select_near_leg

MIN_FORWARD_OF_HIP = 0.01
MIN_INITIAL_CONTACT_TIBIAL_DEG = -5.0
MIN_RELIABLE_CONTACT_COUNT = 2


def _valid_contact_frames(
    payload: dict[str, Any],
    side: str,
    direction: str,
) -> tuple[list[int], list[int]]:
    """Keep contact frames where the tracked foot is visibly in front of its hip."""
    detected = detect_initial_contact_frames(payload, side)
    valid: list[int] = []
    rejected: list[int] = []
    sign = forward_sign(direction)
    roll_deg, _ = _camera_roll_deg(payload)
    for frame_index in detected:
        frame = payload["frames"][frame_index]
        hip = frame_landmark(frame, f"{side}_hip")
        knee = frame_landmark(frame, f"{side}_knee")
        ankle = frame_landmark(frame, f"{side}_ankle")
        points = (hip, knee, ankle)
        if any(point is None for point in points) or min(
            float(point.get("visibility", 1.0)) for point in points if point is not None
        ) < MIN_VISIBILITY:
            rejected.append(frame_index)
            continue
        forward_of_hip = sign * (float(ankle["x"]) - float(hip["x"]))
        if forward_of_hip < MIN_FORWARD_OF_HIP:
            rejected.append(frame_index)
            continue
        tibial_angle = _signed_angle_from_true_vertical(knee, ankle, direction, roll_deg)
        if tibial_angle is None or tibial_angle < MIN_INITIAL_CONTACT_TIBIAL_DEG:
            rejected.append(frame_index)
            continue
        valid.append(frame_index)
    return valid, rejected


def _select_analysis_leg_and_frames(
    payload: dict[str, Any],
    side_leg: str | None,
    direction: str,
) -> tuple[str, list[int], list[int], bool, dict[str, Any]]:
    near_selection = select_near_leg(payload, side_leg)
    near_side = str(near_selection["side"])
    valid, rejected = _valid_contact_frames(payload, near_side, direction)
    selection_source = str(near_selection["source"])

    if valid:
        used_all_frames = False
        frames = valid
    elif not detect_initial_contact_frames(payload, near_side):
        used_all_frames = True
        frames = list(range(len(payload.get("frames", []))))
    else:
        used_all_frames = False
        frames = []

    selection = {
        **near_selection,
        "side": near_side,
        "source": selection_source,
        "valid_initial_contact_count": len(valid),
        "rejected_initial_contact_count": len(rejected),
    }
    return near_side, frames, rejected, used_all_frames, selection


def _analysis_events(
    frames: list[int],
    rejected_frames: list[int],
    used_all_frames: bool,
    leg_selection: dict[str, Any],
) -> dict[str, Any]:
    if used_all_frames:
        return {
            "analysis_frames": {
                "algorithm": "fallback_all_frames_after_initial_contact_detection_failed",
                "frames": frames,
                "count": len(frames),
                "used_for": ["tibial_inclination"],
            },
            "tibial_leg_selection": leg_selection,
        }
    return {
        "initial_contacts": {
            "algorithm": "motion-based transition from airborne descent to supported backward foot motion",
            "frames": frames,
            "count": len(frames),
            "rejected_frames": rejected_frames,
            "rejection_rule": "ankle must be visibly forward of the same-side hip and the tibia cannot already trail true vertical by more than 5 degrees",
            "used_for": ["tibial_inclination"],
        },
        "tibial_leg_selection": leg_selection,
    }


def _camera_roll_deg(payload: dict[str, Any]) -> tuple[float, str]:
    """Return phone/camera roll used to rotate image vertical into true vertical."""
    metadata = payload.get("metadata", {}) if isinstance(payload.get("metadata"), dict) else {}
    for source, value in (
        (str(payload.get("camera_roll_source") or "payload.camera_roll_deg"), payload.get("camera_roll_deg")),
        ("payload.phone_roll_deg", payload.get("phone_roll_deg")),
        ("metadata.camera_roll_deg", metadata.get("camera_roll_deg")),
        ("metadata.phone_roll_deg", metadata.get("phone_roll_deg")),
        ("metadata.roll_deg", metadata.get("roll_deg")),
    ):
        if value is not None:
            return float(value), source
    return 0.0, "assumed_level_no_roll_metadata"


def _true_vertical_unit(roll_deg: float) -> tuple[float, float]:
    """Return true vertical in image coordinates; positive roll is clockwise."""
    roll_rad = math.radians(roll_deg)
    return math.sin(roll_rad), math.cos(roll_rad)


def _signed_angle_from_true_vertical(
    knee: dict[str, Any],
    ankle: dict[str, Any],
    running_direction: str | None,
    roll_deg: float,
) -> float | None:
    tibia_x = float(ankle["x"]) - float(knee["x"])
    tibia_y = float(ankle["y"]) - float(knee["y"])
    tibia_length = math.hypot(tibia_x, tibia_y)
    if tibia_length <= 0:
        return None

    vertical_x, vertical_y = _true_vertical_unit(roll_deg)
    dot = vertical_x * tibia_x + vertical_y * tibia_y
    cross = vertical_x * tibia_y - vertical_y * tibia_x
    angle_magnitude = math.degrees(math.atan2(abs(cross), dot))

    horizontal_x, horizontal_y = vertical_y, -vertical_x
    forward_component = forward_sign(running_direction) * (tibia_x * horizontal_x + tibia_y * horizontal_y)
    sign = 1.0 if forward_component >= 0 else -1.0
    return sign * angle_magnitude


def compute_tibial_inclination(
    payload: dict[str, Any],
    side_leg: str | None = None,
    running_direction: str | None = None,
) -> dict[str, Any]:
    """Compute near-side tibial forward inclination at estimated initial-contact frames."""
    direction_selection = resolve_running_direction(payload, running_direction)
    direction = str(direction_selection["direction"])
    side, candidate_frames, rejected_frames, used_all_frames, leg_selection = _select_analysis_leg_and_frames(
        payload,
        side_leg,
        direction,
    )
    required = [f"{side}_knee", f"{side}_ankle"]
    thresholds = {
        "low": TIBIAL_INCLINATION_LOW_DEG,
        "moderate": TIBIAL_INCLINATION_MODERATE_DEG,
        "high": TIBIAL_INCLINATION_HIGH_DEG,
    }
    quality = quality_for_frames(payload, required)
    if quality["valid_frame_ratio"] < 0.6:
        return insufficient_metric("tibial_inclination", "side", quality, thresholds)

    roll_deg, roll_source = _camera_roll_deg(payload)
    events = _analysis_events(candidate_frames, rejected_frames, used_all_frames, leg_selection)
    values: list[float] = []
    for frame_index in candidate_frames:
        frame = payload["frames"][frame_index]
        knee = frame_landmark(frame, f"{side}_knee")
        ankle = frame_landmark(frame, f"{side}_ankle")
        if knee is None or ankle is None:
            continue
        value = _signed_angle_from_true_vertical(knee, ankle, direction, roll_deg)
        if value is not None:
            values.append(value)

    if not values or (not used_all_frames and len(values) < MIN_RELIABLE_CONTACT_COUNT):
        return insufficient_metric("tibial_inclination", "side", quality, thresholds, events)

    mean_value = safe_mean(values) or 0.0
    max_value = max(values)
    risk = classify_risk(max(max_value, 0.0), TIBIAL_INCLINATION_LOW_DEG, TIBIAL_INCLINATION_MODERATE_DEG)
    messages = {
        "low": "Tibial inclination is within the MVP expected range.",
        "moderate": "Tibial inclination is moderate in the MVP range.",
        "high": "Tibial inclination is high in the MVP range.",
    }
    warnings = [MVP_WARNING]
    if used_all_frames:
        warnings.append("Initial-contact frames were not detected; all valid frames were used for this angle metric.")

    return {
        "metric": "tibial_inclination",
        "view": "side",
        "status": "ok",
        "value": {
            "mean_forward_tibial_inclination_deg": mean_value,
            "max_forward_tibial_inclination_deg": max_value,
            "camera_roll_correction_deg": roll_deg,
            "camera_roll_source": roll_source,
            "camera_roll_confidence": payload.get("camera_roll_confidence"),
            "angle_definition": "signed angle between knee-to-ankle tibial axis and roll-corrected true vertical; positive means ankle is forward of knee",
            "analyzed_leg": side,
            "foot_strike_frame_count": len(candidate_frames),
            "running_direction": direction,
            "running_direction_source": direction_selection["source"],
        },
        "risk_level": risk,
        "thresholds": thresholds,
        "message": messages[risk],
        "quality": quality,
        "events": events,
        "warnings": warnings,
    }
