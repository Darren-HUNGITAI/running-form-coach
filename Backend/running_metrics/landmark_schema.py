"""Landmark JSON loading and access helpers."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any


def load_landmark_json(path: str | Path) -> dict[str, Any]:
    """Load a MediaPipe landmark JSON payload from disk."""
    with Path(path).open("r", encoding="utf-8") as handle:
        return json.load(handle)


def validate_landmark_payload(payload: dict[str, Any]) -> list[str]:
    """Return validation errors for the MVP landmark payload shape."""
    errors: list[str] = []
    if not payload.get("video_id"):
        errors.append("video_id is required")
    if "fps" not in payload:
        errors.append("fps is required")
    if not isinstance(payload.get("frames"), list):
        errors.append("frames must be a list")
        return errors
    for index, frame in enumerate(payload["frames"]):
        if "frame_index" not in frame:
            errors.append(f"frames[{index}].frame_index is required")
        if "landmarks" not in frame or not isinstance(frame["landmarks"], list):
            errors.append(f"frames[{index}].landmarks must be a list")
    return errors


def frame_landmark(frame: dict[str, Any], landmark_name: str) -> dict[str, float] | None:
    """Return a named landmark from a frame."""
    for landmark in frame.get("landmarks", []):
        if landmark.get("name") == landmark_name:
            return landmark
    return None


def timestamp_ms(frame: dict[str, Any]) -> int:
    """Return a frame timestamp in milliseconds."""
    if "timestamp_ms" in frame:
        return int(frame["timestamp_ms"])
    return int(float(frame.get("timestamp_sec", 0.0)) * 1000)
