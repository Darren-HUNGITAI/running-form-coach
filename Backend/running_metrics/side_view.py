"""Shared helpers for side-view metrics."""

from __future__ import annotations

from statistics import median
from typing import Any

from running_metrics.config import MIN_VISIBILITY
from running_metrics.geometry import safe_mean
from running_metrics.landmark_schema import frame_landmark

NEAR_LEG_LANDMARKS = ("hip", "knee", "ankle", "heel", "foot_index")
NEAR_LEG_MIN_VISIBLE_POINTS = 3
NEAR_LEG_MIN_DEPTH_GAP = 0.02
NEAR_LEG_MIN_CONSISTENCY = 0.70
DIRECTION_MIN_X_GAP = 0.015


def normalize_direction(running_direction: str | None) -> str:
    """Normalize supported running direction aliases."""
    if running_direction in {"left", "right_to_left"}:
        return "right_to_left"
    return "left_to_right"


def forward_sign(running_direction: str | None) -> int:
    """Return the x-axis sign for forward motion in normalized image coordinates."""
    return 1 if normalize_direction(running_direction) == "left_to_right" else -1


def resolve_running_direction(payload: dict[str, Any], running_direction: str | None = None) -> dict[str, Any]:
    """Resolve running direction from an override or median nose-to-pelvis position."""
    if running_direction is not None:
        return {
            "direction": normalize_direction(running_direction),
            "source": "user_override",
            "uncertain": False,
            "median_nose_to_pelvis_x": None,
        }

    offsets: list[float] = []
    for frame in payload.get("frames", []):
        nose = frame_landmark(frame, "nose")
        left_hip = frame_landmark(frame, "left_hip")
        right_hip = frame_landmark(frame, "right_hip")
        if nose is None or left_hip is None or right_hip is None:
            continue
        if min(
            float(nose.get("visibility", 1.0)),
            float(left_hip.get("visibility", 1.0)),
            float(right_hip.get("visibility", 1.0)),
        ) < MIN_VISIBILITY:
            continue
        pelvis_x = (float(left_hip["x"]) + float(right_hip["x"])) / 2.0
        offsets.append(float(nose["x"]) - pelvis_x)

    if not offsets:
        return {
            "direction": "left_to_right",
            "source": "default_no_reliable_landmarks",
            "uncertain": True,
            "median_nose_to_pelvis_x": None,
        }

    median_offset = median(offsets)
    return {
        "direction": "left_to_right" if median_offset > 0 else "right_to_left",
        "source": "median_nose_to_pelvis_x",
        "uncertain": abs(median_offset) < DIRECTION_MIN_X_GAP,
        "median_nose_to_pelvis_x": median_offset,
    }


def _leg_depth_for_frame(frame: dict[str, Any], side: str) -> float | None:
    z_values: list[float] = []
    for name in NEAR_LEG_LANDMARKS:
        point = frame_landmark(frame, f"{side}_{name}")
        if point is None or "z" not in point:
            continue
        if float(point.get("visibility", 1.0)) < MIN_VISIBILITY:
            continue
        z_values.append(float(point["z"]))
    if len(z_values) < NEAR_LEG_MIN_VISIBLE_POINTS:
        return None
    return median(z_values)


def _visibility_fallback_side(payload: dict[str, Any]) -> str:
    scores: dict[str, list[float]] = {"left": [], "right": []}
    for frame in payload.get("frames", []):
        for side in scores:
            for name in NEAR_LEG_LANDMARKS:
                point = frame_landmark(frame, f"{side}_{name}")
                if point is not None:
                    scores[side].append(float(point.get("visibility", 0.0)))
    left_score = safe_mean(scores["left"]) or 0.0
    right_score = safe_mean(scores["right"]) or 0.0
    return "left" if left_score >= right_score else "right"


def select_near_leg(payload: dict[str, Any], side_leg: str | None = None) -> dict[str, Any]:
    """Select the camera-facing leg using MediaPipe z-depth over reliable frames."""
    if side_leg in {"left", "right"}:
        return {
            "side": side_leg,
            "source": "user_override",
            "uncertain": False,
            "reason": "side_leg was provided explicitly",
            "left_median_z": None,
            "right_median_z": None,
            "depth_difference": None,
            "left_near_frame_ratio": None,
            "right_near_frame_ratio": None,
            "valid_frame_count": None,
        }

    left_depths: list[float] = []
    right_depths: list[float] = []
    near_votes = {"left": 0, "right": 0}
    valid_vote_count = 0

    for frame in payload.get("frames", []):
        left_depth = _leg_depth_for_frame(frame, "left")
        right_depth = _leg_depth_for_frame(frame, "right")
        if left_depth is None or right_depth is None:
            continue
        left_depths.append(left_depth)
        right_depths.append(right_depth)
        if abs(left_depth - right_depth) >= NEAR_LEG_MIN_DEPTH_GAP:
            near_votes["left" if left_depth < right_depth else "right"] += 1
            valid_vote_count += 1

    if not left_depths or not right_depths:
        fallback_side = _visibility_fallback_side(payload)
        return {
            "side": fallback_side,
            "source": "visibility_fallback_no_reliable_depth",
            "uncertain": True,
            "reason": "not enough reliable z-depth frames for both legs",
            "left_median_z": None,
            "right_median_z": None,
            "depth_difference": None,
            "left_near_frame_ratio": None,
            "right_near_frame_ratio": None,
            "valid_frame_count": 0,
        }

    left_median_z = median(left_depths)
    right_median_z = median(right_depths)
    side = "left" if left_median_z < right_median_z else "right"
    depth_difference = abs(left_median_z - right_median_z)
    selected_ratio = near_votes[side] / valid_vote_count if valid_vote_count else 0.0
    left_ratio = near_votes["left"] / valid_vote_count if valid_vote_count else 0.0
    right_ratio = near_votes["right"] / valid_vote_count if valid_vote_count else 0.0

    reasons: list[str] = []
    if depth_difference < NEAR_LEG_MIN_DEPTH_GAP:
        reasons.append("left-right median z-depth difference is too small")
    if selected_ratio < NEAR_LEG_MIN_CONSISTENCY:
        reasons.append("near-side leg is not temporally consistent enough")

    return {
        "side": side,
        "source": "median_z_depth",
        "uncertain": bool(reasons),
        "reason": "; ".join(reasons) if reasons else "selected leg has smaller median z-depth",
        "left_median_z": left_median_z,
        "right_median_z": right_median_z,
        "depth_difference": depth_difference,
        "left_near_frame_ratio": left_ratio,
        "right_near_frame_ratio": right_ratio,
        "valid_frame_count": len(left_depths),
    }


def choose_side_leg(payload: dict[str, Any], side_leg: str | None) -> str:
    """Choose and lock the near-side leg for side-view metrics."""
    return str(select_near_leg(payload, side_leg)["side"])
