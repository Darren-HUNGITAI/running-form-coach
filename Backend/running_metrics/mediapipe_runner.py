"""MediaPipe video extraction for the running metrics pipeline."""

from __future__ import annotations

import os
from pathlib import Path
from typing import Any, Sequence

from running_metrics.constants import LANDMARK_NAMES
from running_metrics.video_calibration import estimate_camera_roll

DEFAULT_MODEL_PATH = (
    Path(__file__).resolve().parents[1] / "models" / "pose_landmarker_full.task"
)
MODEL_ENV_VAR = "RUNNING_METRICS_POSE_MODEL"


class VideoReadError(RuntimeError):
    """Raised when OpenCV cannot open a video file."""


class VideoMetadataError(RuntimeError):
    """Raised when required video metadata is unavailable."""


class PoseModelNotFoundError(FileNotFoundError):
    """Raised when the MediaPipe Pose Landmarker model is missing."""


def _resolve_model_path(model_path: str | None = None) -> Path:
    """Resolve the Pose Landmarker model path from arg, env var, or default."""
    selected = Path(model_path or os.environ.get(MODEL_ENV_VAR, DEFAULT_MODEL_PATH))
    if not selected.exists():
        raise PoseModelNotFoundError(
            f"Pose Landmarker model not found: {selected}. "
            "Run `python scripts/download_pose_landmarker_model.py` first, "
            f"or set {MODEL_ENV_VAR}."
        )
    return selected


def _landmarks_to_frame(frame_index: int, timestamp_sec: float, landmarks: Sequence[Any] | None) -> dict[str, Any]:
    """Convert MediaPipe landmark objects into the MVP JSON frame schema."""
    converted = []
    for landmark_id, landmark in enumerate(landmarks or []):
        if landmark_id >= len(LANDMARK_NAMES):
            break
        converted.append(
            {
                "id": landmark_id,
                "name": LANDMARK_NAMES[landmark_id],
                "x": float(landmark.x),
                "y": float(landmark.y),
                "z": float(landmark.z),
                "visibility": float(getattr(landmark, "visibility", 1.0)),
            }
        )
    return {"frame_index": frame_index, "timestamp_sec": timestamp_sec, "landmarks": converted}


def extract_pose_landmarks(video_path: str, model_path: str | None = None) -> dict[str, Any]:
    """Extract MediaPipe Pose landmarks from a video into the MVP JSON schema."""
    import cv2
    import mediapipe as mp
    from mediapipe.tasks import python
    from mediapipe.tasks.python import vision

    path = Path(video_path)
    resolved_model_path = _resolve_model_path(model_path)
    camera_calibration = estimate_camera_roll(path)
    cap = cv2.VideoCapture(str(path))
    if not cap.isOpened():
        raise VideoReadError(f"Cannot open video: {video_path}")

    fps = float(cap.get(cv2.CAP_PROP_FPS) or 0.0)
    if fps <= 0:
        cap.release()
        raise VideoMetadataError(f"Cannot read FPS from video: {video_path}")

    width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH) or 0)
    height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT) or 0)
    frames: list[dict[str, Any]] = []

    base_options = python.BaseOptions(model_asset_path=str(resolved_model_path))
    options = vision.PoseLandmarkerOptions(
        base_options=base_options,
        running_mode=vision.RunningMode.VIDEO,
        num_poses=1,
        min_pose_detection_confidence=0.5,
        min_pose_presence_confidence=0.5,
        min_tracking_confidence=0.5,
        output_segmentation_masks=False,
    )
    landmarker = vision.PoseLandmarker.create_from_options(options)
    try:
        frame_index = 0
        while True:
            ok, frame_bgr = cap.read()
            if not ok:
                break
            frame_rgb = cv2.cvtColor(frame_bgr, cv2.COLOR_BGR2RGB)
            mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=frame_rgb)
            timestamp_ms = int(frame_index * 1000 / fps)
            result = landmarker.detect_for_video(mp_image, timestamp_ms)
            landmarks = result.pose_landmarks[0] if result.pose_landmarks else []
            frames.append(_landmarks_to_frame(frame_index, frame_index / fps, landmarks))
            frame_index += 1
    finally:
        landmarker.close()
        cap.release()

    return {
        "video_id": path.stem,
        "fps": fps,
        "view": None,
        "width": width,
        "height": height,
        **camera_calibration,
        "frames": frames,
    }
