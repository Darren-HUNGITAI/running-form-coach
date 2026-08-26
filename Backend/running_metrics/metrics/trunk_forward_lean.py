"""Trunk forward lean metric for side-view landmark JSON."""

from __future__ import annotations

import math
from typing import Any

from running_metrics.config import MVP_WARNING, TRUNK_FORWARD_LEAN_REFERENCE_MAX_DEG, TRUNK_FORWARD_LEAN_REFERENCE_MIN_DEG
from running_metrics.gait_events import create_stance_phases, detect_initial_contact_frames, detect_toe_off_frames
from running_metrics.geometry import midpoint_2d
from running_metrics.landmark_schema import frame_landmark
from running_metrics.report import insufficient_metric, quality_for_frames
from running_metrics.side_view import choose_side_leg, forward_sign, resolve_running_direction


def _camera_roll_deg(payload: dict[str, Any]) -> tuple[float, str]:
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


def _forward_lean_from_points(
    shoulder: dict[str, Any] | None,
    hip: dict[str, Any] | None,
    sign: int,
    width: float,
    height: float,
    roll_deg: float,
) -> float | None:
    if shoulder is None or hip is None:
        return None

    trunk_x = (float(shoulder["x"]) - float(hip["x"])) * width
    trunk_y = (float(shoulder["y"]) - float(hip["y"])) * height
    trunk_length = math.hypot(trunk_x, trunk_y)
    if trunk_length <= 0:
        return None

    roll_rad = math.radians(roll_deg)
    true_up_x = -math.sin(roll_rad)
    true_up_y = -math.cos(roll_rad)
    dot = true_up_x * trunk_x + true_up_y * trunk_y
    cross = true_up_x * trunk_y - true_up_y * trunk_x
    angle_magnitude = math.degrees(math.atan2(abs(cross), dot))

    image_right_x = math.cos(roll_rad)
    image_right_y = -math.sin(roll_rad)
    forward_component = sign * (trunk_x * image_right_x + trunk_y * image_right_y)
    return angle_magnitude if forward_component >= 0 else -angle_magnitude


def _center_trunk_forward_lean_at_frame(
    frame: dict[str, Any],
    sign: int,
    width: float,
    height: float,
    roll_deg: float,
) -> float | None:
    shoulder = midpoint_2d(frame_landmark(frame, "left_shoulder"), frame_landmark(frame, "right_shoulder"))
    hip = midpoint_2d(frame_landmark(frame, "left_hip"), frame_landmark(frame, "right_hip"))
    return _forward_lean_from_points(shoulder, hip, sign, width, height, roll_deg)


def _near_trunk_forward_lean_at_frame(
    frame: dict[str, Any],
    side: str,
    sign: int,
    width: float,
    height: float,
    roll_deg: float,
) -> float | None:
    return _forward_lean_from_points(
        frame_landmark(frame, f"{side}_shoulder"),
        frame_landmark(frame, f"{side}_hip"),
        sign,
        width,
        height,
        roll_deg,
    )


def _stance_frame_ranges(
    payload: dict[str, Any],
    side: str,
) -> tuple[list[range], bool, list[int], list[int]]:
    contacts = detect_initial_contact_frames(payload, side)
    toe_offs = detect_toe_off_frames(payload, side, contacts)
    phases = create_stance_phases(contacts, toe_offs)
    ranges = [
        range(phase.initial_contact, phase.toe_off + 1)
        for phase in phases
        if phase.toe_off >= phase.initial_contact
    ]
    return ranges, not bool(ranges), contacts, toe_offs


def _stance_events(
    stance_ranges: list[range],
    used_all_frames: bool,
    contacts: list[int],
    toe_offs: list[int],
) -> dict[str, Any]:
    if used_all_frames:
        return {
            "initial_contacts": {
                "algorithm": "motion-based transition from airborne descent to supported backward foot motion",
                "frames": contacts,
                "count": len(contacts),
            },
            "toe_offs": {
                "algorithm": "motion-based end of supported foot contact",
                "frames": toe_offs,
                "count": len(toe_offs),
            },
            "midstance_frames": {
                "algorithm": "interior frames between initial contact and toe-off; endpoints excluded",
                "frames": [],
                "count": 0,
                "used_for": ["trunk_forward_lean"],
            },
        }
    return {
        "initial_contacts": {
            "algorithm": "motion-based transition from airborne descent to supported backward foot motion",
            "frames": contacts,
            "count": len(contacts),
        },
        "toe_offs": {
            "algorithm": "motion-based end of supported foot contact",
            "frames": toe_offs,
            "count": len(toe_offs),
        },
        "midstance_intervals": {
            "algorithm": "interior frames between initial contact and toe-off; endpoints excluded",
            "count": len(stance_ranges),
            "used_for": ["trunk_forward_lean"],
            "intervals": [
                {
                    "initial_contact_frame": frame_range.start,
                    "toe_off_frame": frame_range.stop - 1,
                    "frames": list(range(frame_range.start + 1, frame_range.stop - 1)),
                }
                for frame_range in stance_ranges
            ],
        },
    }


def compute_trunk_forward_lean(
    payload: dict[str, Any],
    running_direction: str | None = None,
    side_leg: str | None = None,
) -> dict[str, Any]:
    """Return the maximum midpoint trunk-lean estimate inside stance."""
    side = choose_side_leg(payload, side_leg)
    required = ["left_shoulder", "right_shoulder", "left_hip", "right_hip", f"{side}_heel", f"{side}_foot_index"]
    thresholds = {
        "reference_min_deg": TRUNK_FORWARD_LEAN_REFERENCE_MIN_DEG,
        "reference_max_deg": TRUNK_FORWARD_LEAN_REFERENCE_MAX_DEG,
    }
    quality = quality_for_frames(payload, required)
    if quality["valid_frame_ratio"] < 0.6:
        return insufficient_metric("trunk_forward_lean", "side", quality, thresholds)

    direction_selection = resolve_running_direction(payload, running_direction)
    direction = str(direction_selection["direction"])
    sign = forward_sign(direction)
    width = float(payload.get("width") or 1.0)
    height = float(payload.get("height") or 1.0)
    roll_deg, roll_source = _camera_roll_deg(payload)
    stance_ranges, used_all_frames, contacts, toe_offs = _stance_frame_ranges(payload, side)
    events = _stance_events(stance_ranges, used_all_frames, contacts, toe_offs)
    center_candidates: list[tuple[int, float]] = []
    near_candidates: list[tuple[int, float]] = []
    for frame_range in stance_ranges:
        for frame_index in range(frame_range.start + 1, frame_range.stop - 1):
            frame = payload["frames"][frame_index]
            center_value = _center_trunk_forward_lean_at_frame(frame, sign, width, height, roll_deg)
            near_value = _near_trunk_forward_lean_at_frame(frame, side, sign, width, height, roll_deg)
            if center_value is not None:
                center_candidates.append((frame_index, center_value))
            if near_value is not None:
                near_candidates.append((frame_index, near_value))

    if not center_candidates:
        return insufficient_metric("trunk_forward_lean", "side", quality, thresholds, events)

    center_max = max(center_candidates, key=lambda item: item[1])
    near_max = max(near_candidates, key=lambda item: item[1]) if near_candidates else None
    selected_method = "shoulder_hip_centers"
    selected_frame, selected_value = center_max
    events["trunk_lean_selection"] = {
        "algorithm": "maximum shoulder-and-hip midpoint angle; camera-near angle is diagnostic only",
        "center_candidate": {"frame": center_max[0], "value_deg": center_max[1]},
        "camera_near_candidate": {
            "frame": near_max[0],
            "value_deg": near_max[1],
            "side": side,
        }
        if near_max is not None
        else None,
        "selected_method": selected_method,
        "selected_frame": selected_frame,
        "selected_value_deg": selected_value,
    }
    warnings = [
        MVP_WARNING,
        "These shoulder-to-hip angles exclude head position and cannot by themselves distinguish whole-body lean from local lumbar flexion.",
    ]
    if used_all_frames:
        warnings.append("No initial-contact-to-toe-off interval with interior frames was available.")
    elif len(stance_ranges) < 3:
        warnings.append("Fewer than three stance phases were available; interpret the video average with caution.")

    return {
        "metric": "trunk_forward_lean",
        "view": "side",
        "status": "ok",
        "value": {
            "forward_trunk_lean_deg": selected_value,
            "selected_method": selected_method,
            "selected_frame": selected_frame,
            "center_max_forward_trunk_lean_deg": center_max[1],
            "center_max_frame": center_max[0],
            "camera_near_max_forward_trunk_lean_deg": near_max[1] if near_max is not None else None,
            "camera_near_max_frame": near_max[0] if near_max is not None else None,
            "camera_near_side": side,
            "reference_range_deg": [TRUNK_FORWARD_LEAN_REFERENCE_MIN_DEG, TRUNK_FORWARD_LEAN_REFERENCE_MAX_DEG],
            "shoulder_midpoint_definition": "(left_shoulder + right_shoulder) / 2",
            "hip_midpoint_definition": "(left_hip + right_hip) / 2",
            "center_angle_definition": "signed angle between hip-midpoint-to-shoulder-midpoint vector and roll-corrected true vertical",
            "camera_near_angle_definition": "signed angle between camera-near hip-to-shoulder vector and roll-corrected true vertical",
            "coordinate_scale_source": "payload_width_height" if payload.get("width") and payload.get("height") else "unit_scale_dimensions_unavailable",
            "camera_roll_correction_deg": roll_deg,
            "camera_roll_source": roll_source,
            "camera_roll_confidence": payload.get("camera_roll_confidence"),
            "running_direction": direction,
            "running_direction_source": direction_selection["source"],
            "head_landmarks_used": False,
            "analyzed_leg": side,
            "stance_phase_count": len(stance_ranges),
            "interior_frame_count": len({frame for frame, _ in center_candidates} | {frame for frame, _ in near_candidates}),
        },
        "risk_level": None,
        "thresholds": thresholds,
        "message": f"Selected maximum trunk forward lean is {selected_value:.1f} degrees using {selected_method}; the reference range is 5 to 10 degrees.",
        "quality": quality,
        "events": events,
        "warnings": warnings,
    }
