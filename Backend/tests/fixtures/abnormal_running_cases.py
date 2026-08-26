"""Deterministic landmark cases for exercising abnormal running-form paths."""

from __future__ import annotations

import math
from typing import Any


def _point(
    name: str,
    x: float,
    y: float,
    *,
    z: float = 0.0,
    visibility: float = 1.0,
) -> dict[str, Any]:
    return {
        "name": name,
        "x": x,
        "y": y,
        "z": z,
        "visibility": visibility,
    }


def _treadmill_foot(phase: int) -> tuple[float, float]:
    """Return a periodic foot path with backward support motion after landing."""
    if phase <= 5:
        return 0.85 - 0.04 * phase, 0.88 - 0.01 * phase

    swing_progress = (phase - 5) / 14.0
    return (
        0.65 + 0.21 * swing_progress,
        0.72 - 0.08 * math.sin(math.pi * swing_progress),
    )


def build_side_overstride_case(
    *,
    frame_count: int = 120,
    fps: float = 30.0,
) -> dict[str, Any]:
    """Build a side-view gait whose landing foot is far ahead of the pelvis."""
    frames = []
    for frame_index in range(frame_count):
        right_x, right_y = _treadmill_foot(frame_index % 20)
        left_x, left_y = _treadmill_foot((frame_index + 10) % 20)
        pelvis_y = 0.50 + 0.005 * math.sin(2 * math.pi * frame_index / 20)

        landmarks = [
            _point("nose", 0.60, 0.16),
            _point("left_shoulder", 0.53, 0.28),
            _point("right_shoulder", 0.55, 0.28, z=-0.20),
            _point("left_hip", 0.49, pelvis_y, z=0.10),
            _point("right_hip", 0.50, pelvis_y, z=-0.20),
        ]
        for side, foot_x, foot_y, depth in (
            ("left", left_x, left_y, 0.10),
            ("right", right_x, right_y, -0.20),
        ):
            hip_x = 0.49 if side == "left" else 0.50
            knee_x = hip_x + (foot_x - hip_x) * 0.32
            knee_y = pelvis_y + (foot_y - pelvis_y) * 0.50
            landmarks.extend(
                [
                    _point(f"{side}_knee", knee_x, knee_y, z=depth),
                    _point(f"{side}_ankle", foot_x, foot_y, z=depth),
                    _point(f"{side}_heel", foot_x, foot_y, z=depth),
                    _point(
                        f"{side}_foot_index",
                        foot_x + 0.02,
                        foot_y,
                        z=depth,
                    ),
                ]
            )

        frames.append(
            {
                "frame_index": frame_index,
                "timestamp_ms": frame_index * 1000.0 / fps,
                "landmarks": landmarks,
            }
        )

    return {
        "video_id": "synthetic-side-overstride",
        "fps": fps,
        "width": 1920,
        "height": 1080,
        "view": "side",
        "frames": frames,
    }


def build_side_vertical_oscillation_case(
    *,
    frame_count: int = 120,
    fps: float = 30.0,
) -> dict[str, Any]:
    """Build a side-view gait with exaggerated whole-body vertical travel."""
    payload = build_side_overstride_case(frame_count=frame_count, fps=fps)
    translated_landmarks = {
        "nose",
        "left_shoulder",
        "right_shoulder",
        "left_hip",
        "right_hip",
        "left_knee",
        "right_knee",
    }
    for frame_index, frame in enumerate(payload["frames"]):
        vertical_shift = 0.06 * math.sin(2 * math.pi * frame_index / 20)
        for point in frame["landmarks"]:
            if point["name"] in translated_landmarks:
                point["y"] += vertical_shift

    payload["video_id"] = "synthetic-side-vertical-oscillation"
    return payload


def build_side_low_cadence_case(
    *,
    frame_count: int = 120,
) -> dict[str, Any]:
    """Build the same 20-frame gait cycle at 20 fps, yielding about 120 spm."""
    payload = build_side_overstride_case(
        frame_count=frame_count,
        fps=20.0,
    )
    payload["video_id"] = "synthetic-side-low-cadence"
    return payload


def build_side_low_knee_flexion_case(
    *,
    frame_count: int = 120,
    fps: float = 30.0,
) -> dict[str, Any]:
    """Build a side-view gait with a nearly straight stance-phase knee."""
    payload = build_side_overstride_case(frame_count=frame_count, fps=fps)
    lower_limb_names = {"knee", "ankle", "heel", "foot_index"}
    for frame in payload["frames"]:
        points = {point["name"]: point for point in frame["landmarks"]}
        for side in ("left", "right"):
            hip_x = float(points[f"{side}_hip"]["x"])
            for name in lower_limb_names:
                point = points[f"{side}_{name}"]
                point["x"] = hip_x + 0.24 * (float(point["x"]) - hip_x)

    payload["video_id"] = "synthetic-side-low-knee-flexion"
    return payload


def build_side_excessive_trunk_lean_case(
    *,
    frame_count: int = 120,
    fps: float = 30.0,
) -> dict[str, Any]:
    """Build a side-view gait with the shoulder midpoint far ahead of the hips."""
    payload = build_side_overstride_case(frame_count=frame_count, fps=fps)
    for frame in payload["frames"]:
        points = {point["name"]: point for point in frame["landmarks"]}
        points["left_shoulder"]["x"] = 0.60
        points["right_shoulder"]["x"] = 0.62

    payload["video_id"] = "synthetic-side-excessive-trunk-lean"
    return payload


def build_rear_pelvic_asymmetry_case(
    *,
    frame_count: int = 160,
    fps: float = 30.0,
) -> dict[str, Any]:
    """Build rear-view alternating stances with persistent asymmetric hip drop."""
    frames = []
    for frame_index in range(frame_count):
        left_foot_y = 0.82 + 0.08 * math.cos(
            2 * math.pi * frame_index / 20
        )
        right_foot_y = 0.82 + 0.08 * math.cos(
            2 * math.pi * (frame_index - 10) / 20
        )
        if left_foot_y >= right_foot_y:
            left_hip_y, right_hip_y = 0.50, 0.56
        else:
            left_hip_y, right_hip_y = 0.535, 0.50

        landmarks = [
            _point("left_shoulder", 0.40, 0.25),
            _point("right_shoulder", 0.60, 0.25),
            _point("left_hip", 0.40, left_hip_y),
            _point("right_hip", 0.60, right_hip_y),
        ]
        for side, x, foot_y in (
            ("left", 0.40, left_foot_y),
            ("right", 0.60, right_foot_y),
        ):
            landmarks.extend(
                [
                    _point(f"{side}_ankle", x, foot_y),
                    _point(f"{side}_heel", x, foot_y),
                    _point(f"{side}_foot_index", x, foot_y),
                ]
            )

        frames.append(
            {
                "frame_index": frame_index,
                "timestamp_ms": frame_index * 1000.0 / fps,
                "landmarks": landmarks,
            }
        )

    return {
        "video_id": "synthetic-rear-pelvic-asymmetry",
        "fps": fps,
        "view": "rear",
        "frames": frames,
    }


def build_rear_trunk_rotation_case(
    *,
    frame_count: int = 30,
    fps: float = 30.0,
    rotation_proxy: float = 0.20,
) -> dict[str, Any]:
    """Build rear-view frames with a sustained high diagonal asymmetry proxy."""
    if not 0.0 <= rotation_proxy < 1.0:
        raise ValueError("rotation_proxy must be in the range [0, 1)")

    diagonal_1 = math.hypot(0.20, 0.40)
    diagonal_2 = diagonal_1 * (1 + rotation_proxy) / (1 - rotation_proxy)
    opposite_horizontal = math.sqrt(diagonal_2**2 - 0.40**2)
    frames = []
    for frame_index in range(frame_count):
        frames.append(
            {
                "frame_index": frame_index,
                "timestamp_ms": frame_index * 1000.0 / fps,
                "landmarks": [
                    _point("left_shoulder", 0.40, 0.20),
                    _point(
                        "right_shoulder",
                        0.40 + opposite_horizontal,
                        0.20,
                    ),
                    _point("left_hip", 0.40, 0.60),
                    _point("right_hip", 0.60, 0.60),
                ],
            }
        )

    return {
        "video_id": "synthetic-rear-trunk-rotation",
        "fps": fps,
        "view": "rear",
        "frames": frames,
    }
