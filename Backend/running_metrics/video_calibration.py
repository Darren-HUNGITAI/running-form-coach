"""Video-level camera orientation calibration helpers."""

from __future__ import annotations

import math
from pathlib import Path
from typing import Any


def _axis_deviation_deg(angle_deg: float, limit_deg: float = 10.0) -> float | None:
    """Return a line's signed deviation from its nearest image axis."""
    angle = angle_deg % 180.0
    candidates = (angle, angle - 90.0, angle - 180.0)
    deviation = min(candidates, key=abs)
    return deviation if abs(deviation) <= limit_deg else None


def _weighted_median(samples: list[tuple[float, float]]) -> float:
    ordered = sorted(samples)
    halfway = sum(weight for _, weight in ordered) / 2.0
    cumulative = 0.0
    for value, weight in ordered:
        cumulative += weight
        if cumulative >= halfway:
            return value
    return ordered[-1][0]


def estimate_camera_roll(video_path: str | Path, sample_count: int = 7) -> dict[str, Any]:
    """Estimate phone roll from persistent scene lines near horizontal or vertical."""
    import cv2
    import numpy as np

    capture = cv2.VideoCapture(str(video_path))
    if not capture.isOpened():
        return {
            "camera_roll_deg": 0.0,
            "camera_roll_source": "scene_axis_lines_unavailable_assumed_level",
            "camera_roll_confidence": 0.0,
            "camera_roll_line_count": 0,
        }

    frame_count = int(capture.get(cv2.CAP_PROP_FRAME_COUNT) or 0)
    if frame_count <= 0:
        capture.release()
        return {
            "camera_roll_deg": 0.0,
            "camera_roll_source": "scene_axis_lines_unavailable_assumed_level",
            "camera_roll_confidence": 0.0,
            "camera_roll_line_count": 0,
        }

    samples: list[tuple[float, float]] = []
    for frame_index in np.linspace(0, frame_count - 1, sample_count, dtype=int):
        capture.set(cv2.CAP_PROP_POS_FRAMES, int(frame_index))
        ok, image = capture.read()
        if not ok:
            continue
        height, width = image.shape[:2]
        scale = min(1.0, 960.0 / max(width, 1))
        if scale < 1.0:
            image = cv2.resize(image, (int(width * scale), int(height * scale)))
        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        edges = cv2.Canny(gray, 60, 160)
        min_length = max(60, int(min(image.shape[:2]) * 0.12))
        lines = cv2.HoughLinesP(
            edges,
            1,
            np.pi / 360,
            threshold=80,
            minLineLength=min_length,
            maxLineGap=15,
        )
        if lines is None:
            continue
        for x1, y1, x2, y2 in lines.reshape(-1, 4):
            dx = int(x2) - int(x1)
            dy = int(y2) - int(y1)
            length = math.hypot(dx, dy)
            deviation = _axis_deviation_deg(math.degrees(math.atan2(dy, dx)))
            if deviation is not None:
                samples.append((deviation, length))
    capture.release()

    if len(samples) < 10:
        return {
            "camera_roll_deg": 0.0,
            "camera_roll_source": "scene_axis_lines_unavailable_assumed_level",
            "camera_roll_confidence": 0.0,
            "camera_roll_line_count": len(samples),
        }

    bin_width = 0.5
    histogram: dict[int, float] = {}
    for deviation, weight in samples:
        bin_index = int(round(deviation / bin_width))
        histogram[bin_index] = histogram.get(bin_index, 0.0) + weight
    modal_bin = max(histogram, key=histogram.get)
    modal_deviation = modal_bin * bin_width
    cluster = [(value, weight) for value, weight in samples if abs(value - modal_deviation) <= 1.0]
    cluster_weight = sum(weight for _, weight in cluster)
    total_weight = sum(weight for _, weight in samples)
    confidence = cluster_weight / total_weight if total_weight else 0.0
    scene_axis_deviation = _weighted_median(cluster)

    return {
        "camera_roll_deg": -scene_axis_deviation,
        "camera_roll_source": "estimated_from_scene_axis_lines",
        "camera_roll_confidence": confidence,
        "camera_roll_line_count": len(samples),
    }
