"""Unified side-view and rear-view video gate for Running Form Coach.

The frontend must tell the backend which camera view was requested.  This
module then samples the video, builds a video-level summary from valid sampled
frames, and applies the public demo threshold family for that view.

The same MediaPipe pass also builds the normalized landmark time series used
by the selected view's running-metric adapter. A failed gate returns
user-facing reasons and asks the frontend to let the user choose between
retaking the video and continuing despite the warning.
"""

from __future__ import annotations

import argparse
import json
import math
import shutil
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path
from statistics import mean

import cv2
import mediapipe as mp
import numpy as np

from posterior_running_metrics import analyze_posterior_landmarks
from running_metrics.constants import LANDMARK_NAMES
from running_metrics.video_calibration import estimate_camera_roll
from side_running_metrics import analyze_side_landmarks
from video_trim import MAX_TRIM_SECONDS, AnalysisWindow, analysis_frame_window
from mediapipe.tasks.python import vision
from mediapipe.tasks.python.core.base_options import BaseOptions


SUPPORTED_VIEWS = {"auto", "side", "rear"}
MAX_ANALYSIS_SECONDS = MAX_TRIM_SECONDS
VIEW_ALIASES = {
    "auto": "auto",
    "自動": "auto",
    "自動偵測": "auto",
    "side": "side",
    "側方": "side",
    "正側方": "side",
    "rear": "rear",
    "後方": "rear",
    "正後方": "rear",
}
VIEW_LABELS = {
    "side": "正側方",
    "rear": "正後方",
}
MODEL_DIR = Path(__file__).with_name("models")
MODEL_PATH = MODEL_DIR / "pose_landmarker_full.task"
REAR_MODEL_PATH = MODEL_DIR / "rear_pose_landmarker_full.task"

# ---------------------------------------------------------------------------
# Public demo precheck parameters
#
# Keep the deployable gate values and measurement formulas together in this
# single file so the backend only needs to import this module.
# ---------------------------------------------------------------------------

SIDE_SAMPLE_EVERY_N_FRAMES = 1
SIDE_MIN_VALID_FRAME_RATIO = 0.90
SIDE_MIN_BODY_HEIGHT_RATIO = 0.55
SIDE_MAX_BODY_HEIGHT_RATIO = 0.85
SIDE_MIN_AVG_KEYPOINT_VISIBILITY = 0.80
SIDE_MIN_SHOULDER_RATIO = 0.00
SIDE_MAX_SHOULDER_RATIO = 0.14
SIDE_MIN_HIP_RATIO = 0.00
SIDE_MAX_HIP_RATIO = 0.12
SIDE_MIN_SHOULDER_Z_DEPTH_RATIO = 0.50
SIDE_MAX_SHOULDER_Z_DEPTH_RATIO = 1.00
SIDE_MIN_HIP_Z_DEPTH_RATIO = 0.30
SIDE_MAX_HIP_Z_DEPTH_RATIO = 0.70

REAR_SAMPLE_EVERY_N_FRAMES = 1
REAR_MIN_VALID_FRAME_RATIO = 0.90
REAR_MIN_BODY_HEIGHT_RATIO = 0.55
REAR_MAX_BODY_HEIGHT_RATIO = 0.85
REAR_MIN_AVG_KEYPOINT_VISIBILITY = 0.80
REAR_MIN_FULL_BODY_IN_FRAME_RATIO = 0.95
REAR_MAX_CENTER_OFFSET_RATIO = 0.15
REAR_MIN_HIP_RATIO = 0.10
REAR_MAX_HIP_RATIO = 0.22
REAR_MAX_HIP_Z_DEPTH_RATIO = 0.25
CAPTURE_VIEW_ALGORITHM_VERSION = "public-demo-v1"

# MediaPipe detection and full-body framing settings.  These are implementation
# settings rather than user-calibrated pass/fail thresholds.
NUM_REAR_POSES_TO_DETECT = 1
MAX_PRIMARY_SUBJECT_CENTER_OFFSET_RATIO = 0.50
MIN_FULL_BODY_LANDMARK_PRESENCE = 0.50
FULL_BODY_FRAME_EDGE_MARGIN_RATIO = 0.01
HEAD_TOP_ABOVE_SHOULDER_BODY_RATIO = 0.22

MAIN_VISIBILITY_LANDMARKS = (
    vision.PoseLandmark.LEFT_SHOULDER,
    vision.PoseLandmark.RIGHT_SHOULDER,
    vision.PoseLandmark.LEFT_HIP,
    vision.PoseLandmark.RIGHT_HIP,
    vision.PoseLandmark.LEFT_KNEE,
    vision.PoseLandmark.RIGHT_KNEE,
    vision.PoseLandmark.LEFT_ANKLE,
    vision.PoseLandmark.RIGHT_ANKLE,
)

HEAD_IN_FRAME_LANDMARKS = (
    vision.PoseLandmark.NOSE,
    vision.PoseLandmark.LEFT_EYE,
    vision.PoseLandmark.RIGHT_EYE,
    vision.PoseLandmark.LEFT_EAR,
    vision.PoseLandmark.RIGHT_EAR,
)


class PoseModelUnavailableError(FileNotFoundError):
    """Raised when an optional local MediaPipe model asset is unavailable."""


def _require_model_asset(view: str) -> Path:
    selected_model_path = get_pose_model_path(view)
    if not selected_model_path.is_file():
        raise PoseModelUnavailableError(
            "Pose model is unavailable. Configure a local model asset before analysis."
        )
    return selected_model_path

FULL_BODY_REQUIRED_LANDMARKS = (
    vision.PoseLandmark.LEFT_SHOULDER,
    vision.PoseLandmark.RIGHT_SHOULDER,
    vision.PoseLandmark.LEFT_HIP,
    vision.PoseLandmark.RIGHT_HIP,
    vision.PoseLandmark.LEFT_KNEE,
    vision.PoseLandmark.RIGHT_KNEE,
    vision.PoseLandmark.LEFT_ANKLE,
    vision.PoseLandmark.RIGHT_ANKLE,
    vision.PoseLandmark.LEFT_HEEL,
    vision.PoseLandmark.RIGHT_HEEL,
    vision.PoseLandmark.LEFT_FOOT_INDEX,
    vision.PoseLandmark.RIGHT_FOOT_INDEX,
)


def get_landmark_visibility(landmark) -> float:
    visibility = getattr(landmark, "visibility", None)
    if visibility is not None:
        return float(visibility)
    presence = getattr(landmark, "presence", None)
    return float(presence) if presence is not None else 0.0


def get_landmark_presence(landmark) -> float:
    presence = getattr(landmark, "presence", None)
    if presence is not None:
        return float(presence)
    visibility = getattr(landmark, "visibility", None)
    return float(visibility) if visibility is not None else 0.0


def get_pose_model_path(view: str) -> Path:
    """Return the model asset selected by the view's extraction contract."""
    return REAR_MODEL_PATH if normalize_view(view) == "rear" else MODEL_PATH


def get_model_asset_path(view: str = "side") -> str:
    selected_model_path = _require_model_asset(view)
    model_path = str(selected_model_path)
    if model_path.isascii():
        return model_path

    temp_model_path = Path(tempfile.gettempdir()) / selected_model_path.name
    if (
        not temp_model_path.exists()
        or temp_model_path.stat().st_size != selected_model_path.stat().st_size
    ):
        shutil.copy2(selected_model_path, temp_model_path)
    return str(temp_model_path)


def create_pose_landmarker(view: str) -> vision.PoseLandmarker:
    normalized_view = normalize_view(view)
    options = vision.PoseLandmarkerOptions(
        base_options=BaseOptions(
            model_asset_path=get_model_asset_path(normalized_view)
        ),
        running_mode=vision.RunningMode.VIDEO,
        num_poses=1 if normalized_view == "side" else NUM_REAR_POSES_TO_DETECT,
        min_pose_detection_confidence=0.5,
        min_pose_presence_confidence=0.5,
        min_tracking_confidence=0.5,
        output_segmentation_masks=False,
    )
    return vision.PoseLandmarker.create_from_options(options)


def get_pose_center_offset_ratio(pose_landmarks) -> float:
    left_hip = pose_landmarks[vision.PoseLandmark.LEFT_HIP]
    right_hip = pose_landmarks[vision.PoseLandmark.RIGHT_HIP]
    hip_center_x = (float(left_hip.x) + float(right_hip.x)) / 2
    return abs(hip_center_x - 0.5) / 0.5


def select_primary_rear_pose(pose_candidates):
    if not pose_candidates:
        return None

    primary_pose = min(pose_candidates, key=get_pose_center_offset_ratio)
    if (
        get_pose_center_offset_ratio(primary_pose)
        > MAX_PRIMARY_SUBJECT_CENTER_OFFSET_RATIO
    ):
        return None
    return primary_pose


def detect_pose_for_frame(landmarker, frame, timestamp_ms: int, view: str):
    rgb_frame = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
    rgb_frame = np.ascontiguousarray(rgb_frame)
    mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb_frame)
    result = landmarker.detect_for_video(mp_image, timestamp_ms)

    if normalize_view(view) == "rear":
        return select_primary_rear_pose(result.pose_landmarks)
    if result.pose_landmarks:
        return result.pose_landmarks[0]
    return None


def calculate_side_frame_measurements(
    pose_landmarks,
    image_width: int,
    image_height: int,
) -> dict | None:
    if image_width <= 0 or image_height <= 0:
        return None

    nose = pose_landmarks[vision.PoseLandmark.NOSE]
    left_shoulder = pose_landmarks[vision.PoseLandmark.LEFT_SHOULDER]
    right_shoulder = pose_landmarks[vision.PoseLandmark.RIGHT_SHOULDER]
    left_hip = pose_landmarks[vision.PoseLandmark.LEFT_HIP]
    right_hip = pose_landmarks[vision.PoseLandmark.RIGHT_HIP]
    left_ankle = pose_landmarks[vision.PoseLandmark.LEFT_ANKLE]
    right_ankle = pose_landmarks[vision.PoseLandmark.RIGHT_ANKLE]

    body_height_ratio = max(float(left_ankle.y), float(right_ankle.y)) - float(
        nose.y
    )
    if body_height_ratio <= 0:
        return None

    z_body_scale = body_height_ratio * image_height / image_width
    if z_body_scale <= 0:
        return None

    return {
        "body_height_ratio": body_height_ratio,
        "avg_keypoint_visibility": mean(
            get_landmark_visibility(pose_landmarks[index])
            for index in MAIN_VISIBILITY_LANDMARKS
        ),
        "shoulder_ratio": abs(float(left_shoulder.x) - float(right_shoulder.x))
        / body_height_ratio,
        "hip_ratio": abs(float(left_hip.x) - float(right_hip.x))
        / body_height_ratio,
        "shoulder_z_depth_ratio": abs(
            float(left_shoulder.z) - float(right_shoulder.z)
        )
        / z_body_scale,
        "hip_z_depth_ratio": abs(float(left_hip.z) - float(right_hip.z))
        / z_body_scale,
    }


def is_reliably_in_frame(landmark) -> bool:
    margin = FULL_BODY_FRAME_EDGE_MARGIN_RATIO
    return (
        margin <= float(landmark.x) <= 1.0 - margin
        and margin <= float(landmark.y) <= 1.0 - margin
        and get_landmark_presence(landmark) >= MIN_FULL_BODY_LANDMARK_PRESENCE
    )


def is_full_body_in_frame(pose_landmarks, body_height_ratio: float) -> bool:
    if not all(
        is_reliably_in_frame(pose_landmarks[index])
        for index in FULL_BODY_REQUIRED_LANDMARKS
    ):
        return False

    reliable_head_landmarks = [
        pose_landmarks[index]
        for index in HEAD_IN_FRAME_LANDMARKS
        if is_reliably_in_frame(pose_landmarks[index])
    ]
    if not reliable_head_landmarks:
        return False

    left_shoulder = pose_landmarks[vision.PoseLandmark.LEFT_SHOULDER]
    right_shoulder = pose_landmarks[vision.PoseLandmark.RIGHT_SHOULDER]
    shoulder_center_y = (float(left_shoulder.y) + float(right_shoulder.y)) / 2
    estimated_head_top_y = (
        shoulder_center_y
        - body_height_ratio * HEAD_TOP_ABOVE_SHOULDER_BODY_RATIO
    )
    return estimated_head_top_y >= FULL_BODY_FRAME_EDGE_MARGIN_RATIO


def calculate_rear_frame_measurements(
    pose_landmarks,
    image_width: int,
    image_height: int,
) -> dict | None:
    if image_width <= 0 or image_height <= 0:
        return None

    nose = pose_landmarks[vision.PoseLandmark.NOSE]
    left_hip = pose_landmarks[vision.PoseLandmark.LEFT_HIP]
    right_hip = pose_landmarks[vision.PoseLandmark.RIGHT_HIP]
    left_ankle = pose_landmarks[vision.PoseLandmark.LEFT_ANKLE]
    right_ankle = pose_landmarks[vision.PoseLandmark.RIGHT_ANKLE]

    body_height_ratio = max(float(left_ankle.y), float(right_ankle.y)) - float(
        nose.y
    )
    if body_height_ratio <= 0:
        return None

    z_body_scale = body_height_ratio * image_height / image_width
    if z_body_scale <= 0:
        return None

    hip_center_x = (float(left_hip.x) + float(right_hip.x)) / 2
    hip_width = abs(float(left_hip.x) - float(right_hip.x))

    return {
        "body_height_ratio": body_height_ratio,
        "avg_keypoint_visibility": mean(
            get_landmark_visibility(pose_landmarks[index])
            for index in MAIN_VISIBILITY_LANDMARKS
        ),
        "full_body_in_frame_ratio": float(
            is_full_body_in_frame(pose_landmarks, body_height_ratio)
        ),
        "center_offset_ratio": abs(hip_center_x - 0.5) / 0.5,
        "hip_ratio": (hip_width / body_height_ratio)
        * (image_width / image_height),
        "hip_z_depth_ratio": abs(float(left_hip.z) - float(right_hip.z))
        / z_body_scale,
    }


def calculate_side_video_stats(
    sampled_frames: int,
    detected_frames: int,
    frame_measurements: list[dict],
) -> dict:
    valid_frame_ratio = detected_frames / sampled_frames if sampled_frames else 0.0
    metric_names = (
        "body_height_ratio",
        "avg_keypoint_visibility",
        "shoulder_ratio",
        "hip_ratio",
        "shoulder_z_depth_ratio",
        "hip_z_depth_ratio",
    )
    stats = {"valid_frame_ratio": round(valid_frame_ratio, 4)}
    for name in metric_names:
        stats[name] = (
            round(mean(item[name] for item in frame_measurements), 4)
            if frame_measurements
            else 0.0
        )
    return stats


def calculate_rear_video_stats(
    sampled_frames: int,
    valid_frames: int,
    frame_measurements: list[dict],
) -> dict:
    metric_names = (
        "body_height_ratio",
        "avg_keypoint_visibility",
        "full_body_in_frame_ratio",
        "center_offset_ratio",
        "hip_ratio",
        "hip_z_depth_ratio",
    )
    summary = {
        "sampled_frames": sampled_frames,
        "valid_frames": valid_frames,
        "valid_frame_ratio": round(
            valid_frames / sampled_frames if sampled_frames else 0.0,
            4,
        ),
    }
    for name in metric_names:
        summary[name] = (
            round(mean(item[name] for item in frame_measurements), 4)
            if frame_measurements
            else 0.0
        )
    return summary


def build_rear_landmark_frame(
    pose_landmarks,
    *,
    frame_index: int,
    timestamp_ms: float,
) -> dict:
    """Convert one MediaPipe result into the public demo normalized JSON seam."""
    landmark_names = {
        vision.PoseLandmark.LEFT_SHOULDER: "left_shoulder",
        vision.PoseLandmark.RIGHT_SHOULDER: "right_shoulder",
        vision.PoseLandmark.LEFT_HIP: "left_hip",
        vision.PoseLandmark.RIGHT_HIP: "right_hip",
        vision.PoseLandmark.LEFT_HEEL: "left_heel",
        vision.PoseLandmark.RIGHT_HEEL: "right_heel",
        vision.PoseLandmark.LEFT_ANKLE: "left_ankle",
        vision.PoseLandmark.RIGHT_ANKLE: "right_ankle",
        vision.PoseLandmark.LEFT_FOOT_INDEX: "left_foot_index",
        vision.PoseLandmark.RIGHT_FOOT_INDEX: "right_foot_index",
    }
    return {
        "frame_index": frame_index,
        "timestamp_ms": timestamp_ms,
        "landmarks": [
            {
                "id": int(index),
                "name": name,
                "x": float(pose_landmarks[index].x),
                "y": float(pose_landmarks[index].y),
                "z": float(pose_landmarks[index].z),
                "visibility": get_landmark_visibility(pose_landmarks[index]),
                "presence": float(
                    getattr(pose_landmarks[index], "presence", 1.0)
                ),
            }
            for index, name in landmark_names.items()
        ],
    }


def build_side_landmark_frame(
    pose_landmarks,
    *,
    frame_index: int,
    timestamp_ms: float,
) -> dict:
    """Convert one side-view MediaPipe result into the snapshot JSON seam."""
    return {
        "frame_index": frame_index,
        "timestamp_ms": timestamp_ms,
        "landmarks": [
            {
                "id": index,
                "name": name,
                "x": float(pose_landmarks[index].x),
                "y": float(pose_landmarks[index].y),
                "z": float(pose_landmarks[index].z),
                "visibility": get_landmark_visibility(pose_landmarks[index]),
                "presence": float(
                    getattr(pose_landmarks[index], "presence", 1.0)
                ),
            }
            for index, name in enumerate(LANDMARK_NAMES)
        ],
    }


@dataclass(frozen=True)
class GateRule:
    """One video-level threshold and its user-facing failure messages."""

    name: str
    minimum: float | None = None
    maximum: float | None = None
    maximum_inclusive: bool = True
    formula: str = ""
    message_too_low: str = ""
    message_too_high: str = ""

    def expected_text(self) -> str:
        if self.minimum is not None and self.maximum is not None:
            right_operator = "≤" if self.maximum_inclusive else "<"
            return f"{self.minimum:.2f} ≤ 數值 {right_operator} {self.maximum:.2f}"
        if self.minimum is not None:
            return f"數值 ≥ {self.minimum:.2f}"
        if self.maximum is not None:
            operator = "≤" if self.maximum_inclusive else "<"
            return f"數值 {operator} {self.maximum:.2f}"
        return "無"


SIDE_RULES = (
    GateRule(
        name="valid_frame_ratio",
        minimum=SIDE_MIN_VALID_FRAME_RATIO,
        formula="偵測到人體的取樣畫面數 / 全部取樣畫面數",
        message_too_low=(
            "影片中的人體偵測不穩定，請確認跑者全身清楚入鏡，並避免畫面太暗或晃動。"
        ),
    ),
    GateRule(
        name="body_height_ratio",
        minimum=SIDE_MIN_BODY_HEIGHT_RATIO,
        maximum=SIDE_MAX_BODY_HEIGHT_RATIO,
        formula="腳踝 y 座標 - 鼻子 y 座標",
        message_too_low=(
            "跑者在畫面中太小，請讓跑者靠近鏡頭一點，讓全身關節更清楚。"
        ),
        message_too_high=(
            "跑者在畫面中太大，頭部或腳部可能被截掉，請將鏡頭稍微退遠。"
        ),
    ),
    GateRule(
        name="avg_keypoint_visibility",
        minimum=SIDE_MIN_AVG_KEYPOINT_VISIBILITY,
        formula="肩、髖、膝、腳踝的平均可見度",
        message_too_low=(
            "主要關節偵測不清楚，請確認肩膀、髖部、膝蓋和腳踝都沒有被遮住。"
        ),
    ),
    GateRule(
        name="shoulder_ratio",
        minimum=SIDE_MIN_SHOULDER_RATIO,
        maximum=SIDE_MAX_SHOULDER_RATIO,
        formula="左右肩膀的畫面寬度 / 身體畫面高度",
        message_too_low="左右肩膀幾乎完全重疊，請確認肩膀關節沒有被遮擋。",
        message_too_high=(
            "肩寬比例過大，鏡頭不夠正側面；請把鏡頭移到跑步機正側邊。"
        ),
    ),
    GateRule(
        name="hip_ratio",
        minimum=SIDE_MIN_HIP_RATIO,
        maximum=SIDE_MAX_HIP_RATIO,
        formula="左右髖部的畫面寬度 / 身體畫面高度",
        message_too_low="左右髖部幾乎完全重疊，請確認髖部關節沒有被遮擋。",
        message_too_high=(
            "髖寬比例過大，鏡頭不夠正側面；請把鏡頭移到跑步機正側邊。"
        ),
    ),
    GateRule(
        name="shoulder_z_depth_ratio",
        minimum=SIDE_MIN_SHOULDER_Z_DEPTH_RATIO,
        maximum=SIDE_MAX_SHOULDER_Z_DEPTH_RATIO,
        formula="左右肩膀 Z 差 / 經畫面比例修正的身體高度",
        message_too_low=(
            "左右肩膀的前後深度差太小，鏡頭可能接近正面或正後方；請改成正側面拍攝。"
        ),
        message_too_high=(
            "左右肩膀的前後深度差超出上限，請避免身體大幅旋轉並確認關節點沒有跳動。"
        ),
    ),
    GateRule(
        name="hip_z_depth_ratio",
        minimum=SIDE_MIN_HIP_Z_DEPTH_RATIO,
        maximum=SIDE_MAX_HIP_Z_DEPTH_RATIO,
        formula="左右髖部 Z 差 / 經畫面比例修正的身體高度",
        message_too_low=(
            "左右髖部的前後深度差太小，鏡頭可能接近正面或正後方；請改成正側面拍攝。"
        ),
        message_too_high=(
            "左右髖部的前後深度差超出上限，請避免身體大幅旋轉並確認關節點沒有跳動。"
        ),
    ),
)


REAR_RULES = (
    GateRule(
        name="valid_frame_ratio",
        minimum=REAR_MIN_VALID_FRAME_RATIO,
        formula="有效取樣畫面數 / 全部取樣畫面數",
        message_too_low=(
            "影片中的人體偵測不穩定，請確認跑者全身清楚入鏡，並避免畫面太暗或晃動。"
        ),
    ),
    GateRule(
        name="body_height_ratio",
        minimum=REAR_MIN_BODY_HEIGHT_RATIO,
        maximum=REAR_MAX_BODY_HEIGHT_RATIO,
        formula="腳踝 y 座標 - 鼻子 y 座標",
        message_too_low=(
            "跑者在畫面中太小，請讓跑者靠近鏡頭一點，讓全身關節更清楚。"
        ),
        message_too_high=(
            "跑者在畫面中太大，頭部或腳部可能被截掉，請將鏡頭稍微退遠。"
        ),
    ),
    GateRule(
        name="avg_keypoint_visibility",
        minimum=REAR_MIN_AVG_KEYPOINT_VISIBILITY,
        formula="肩、髖、膝、腳踝的平均可見度",
        message_too_low=(
            "主要關節偵測不清楚，請確認肩膀、髖部、膝蓋和腳踝都沒有被遮住。"
        ),
    ),
    GateRule(
        name="full_body_in_frame_ratio",
        minimum=REAR_MIN_FULL_BODY_IN_FRAME_RATIO,
        formula="全身可靠入鏡的有效畫面數 / 全部有效畫面數",
        message_too_low=(
            "全身完整入鏡的畫面比例不足，請確認頭頂、雙腳與左右肢體都沒有超出畫面。"
        ),
    ),
    GateRule(
        name="center_offset_ratio",
        maximum=REAR_MAX_CENTER_OFFSET_RATIO,
        maximum_inclusive=False,
        formula="abs(髖部中心 x - 畫面中心 x) / 半個畫面寬度",
        message_too_high=(
            "跑者離畫面中央太遠，請將鏡頭對準跑步機正後方，讓髖部中心靠近畫面中央。"
        ),
    ),
    GateRule(
        name="hip_ratio",
        minimum=REAR_MIN_HIP_RATIO,
        maximum=REAR_MAX_HIP_RATIO,
        formula="(左右髖寬 / 身體畫面高度) × 畫面寬高比修正",
        message_too_low=(
            "髖寬比例太小，鏡頭可能不是正後方，或左右髖部關節辨識不完整。"
        ),
        message_too_high=(
            "髖寬比例太大，鏡頭可能偏向側面；請將鏡頭移到跑步機正後方。"
        ),
    ),
    GateRule(
        name="hip_z_depth_ratio",
        maximum=REAR_MAX_HIP_Z_DEPTH_RATIO,
        maximum_inclusive=False,
        formula="左右髖部 Z 差 / 經畫面比例修正的身體高度",
        message_too_high=(
            "左右髖部的前後深度差太大，鏡頭可能偏向側面；請由跑步機正後方拍攝。"
        ),
    ),
)


def normalize_view(view: str) -> str:
    """Return the canonical view name accepted by the backend contract."""

    normalized = VIEW_ALIASES.get(view.strip().lower())
    if normalized is None:
        supported = ", ".join(sorted(SUPPORTED_VIEWS))
        raise ValueError(f"不支援的拍攝視角：{view}。請使用：{supported}")
    return normalized


def resolve_manual_capture_view(view: str, facing: str | None) -> dict:
    """Return canonical fields for an authoritative concrete user selection."""

    normalized_view = normalize_view(view)
    if normalized_view == "auto":
        raise ValueError("Auto Detect is not a manual capture view.")
    if normalized_view == "rear":
        return {
            "view": "rear",
            "facing": None,
            "direction": "Posterior View",
            "running_direction": None,
        }

    normalized_facing = (
        facing.strip().lower() or None if isinstance(facing, str) else None
    )
    if normalized_facing not in {"left", "right"}:
        raise ValueError("Side view requires facing=left or facing=right.")
    return {
        "view": "side",
        "facing": normalized_facing,
        "direction": (
            "Side View — Left"
            if normalized_facing == "left"
            else "Side View — Right"
        ),
        "running_direction": (
            "right_to_left" if normalized_facing == "left" else "left_to_right"
        ),
    }


def _indeterminate_capture_view(evidence: dict) -> dict:
    return {
        "status": "indeterminate",
        "resolved_view": None,
        "facing": None,
        "direction": None,
        "confidence": 0.0,
        "algorithm_version": CAPTURE_VIEW_ALGORITHM_VERSION,
        "evidence": evidence,
    }


def resolve_capture_view(side_summary: dict) -> dict:
    """Resolve a concrete capture view from side-model video evidence."""

    geometry_names = (
        "valid_frame_ratio",
        "shoulder_ratio",
        "hip_ratio",
        "shoulder_z_depth_ratio",
        "hip_z_depth_ratio",
    )
    geometry_values = {name: side_summary.get(name) for name in geometry_names}
    evidence = {
        "geometry": {
            "values": geometry_values,
            "side_checks": {},
        },
        "running_direction": side_summary.get("running_direction"),
    }

    try:
        numeric_values = {
            name: float(value) for name, value in geometry_values.items()
        }
    except (TypeError, ValueError):
        return _indeterminate_capture_view(evidence)
    if not all(math.isfinite(value) for value in numeric_values.values()):
        return _indeterminate_capture_view(evidence)

    geometry_checks = {
        "shoulder_overlap": numeric_values["shoulder_ratio"]
        <= SIDE_MAX_SHOULDER_RATIO,
        "hip_overlap": numeric_values["hip_ratio"] <= SIDE_MAX_HIP_RATIO,
        "shoulder_depth": numeric_values["shoulder_z_depth_ratio"]
        >= SIDE_MIN_SHOULDER_Z_DEPTH_RATIO,
        "hip_depth": numeric_values["hip_z_depth_ratio"]
        >= SIDE_MIN_HIP_Z_DEPTH_RATIO,
    }
    evidence["geometry"]["side_checks"] = geometry_checks
    if numeric_values["valid_frame_ratio"] < SIDE_MIN_VALID_FRAME_RATIO:
        return _indeterminate_capture_view(evidence)
    if not any(geometry_checks.values()):
        return {
            "status": "resolved",
            "resolved_view": "rear",
            "facing": None,
            "direction": "Posterior View",
            "confidence": 1.0,
            "algorithm_version": CAPTURE_VIEW_ALGORITHM_VERSION,
            "evidence": evidence,
        }

    direction = side_summary.get("running_direction")
    if not all(geometry_checks.values()) or not isinstance(direction, dict):
        return _indeterminate_capture_view(evidence)
    if direction.get("uncertain") or direction.get("direction") not in {
        "left_to_right",
        "right_to_left",
    }:
        return _indeterminate_capture_view(evidence)

    facing = "left" if direction["direction"] == "right_to_left" else "right"
    label = "Side View — Left" if facing == "left" else "Side View — Right"
    return {
        "status": "resolved",
        "resolved_view": "side",
        "facing": facing,
        "direction": label,
        "confidence": 1.0,
        "algorithm_version": CAPTURE_VIEW_ALGORITHM_VERSION,
        "evidence": evidence,
    }


def get_rules(view: str) -> tuple[GateRule, ...]:
    normalized_view = normalize_view(view)
    if normalized_view == "auto":
        raise ValueError(
            "Auto Detect must use the capture-view workflow before a concrete capture view gate."
        )
    return SIDE_RULES if normalized_view == "side" else REAR_RULES


def get_sample_every_n_frames(view: str) -> int:
    normalized_view = normalize_view(view)
    if normalized_view == "auto":
        raise ValueError(
            "Auto Detect must resolve to a concrete capture view before frame extraction."
        )
    if normalized_view == "side":
        return SIDE_SAMPLE_EVERY_N_FRAMES
    return REAR_SAMPLE_EVERY_N_FRAMES


def _extract_video_summary(
    video_path: Path,
    view: str,
    *,
    analysis_window: AnalysisWindow | None = None,
    running_direction: str | None = None,
) -> dict:
    """Run MediaPipe once and return the view-specific video-level summary."""

    normalized_view = normalize_view(view)
    sample_every = get_sample_every_n_frames(normalized_view)
    cap = cv2.VideoCapture(str(video_path))
    if not cap.isOpened():
        raise ValueError(f"無法開啟影片：{video_path}")

    fps = cap.get(cv2.CAP_PROP_FPS)
    if fps <= 0:
        fps = 30
    start_seconds = analysis_window.start_seconds if analysis_window is not None else 0.0
    selected_duration = analysis_window.duration_seconds if analysis_window is not None else MAX_ANALYSIS_SECONDS
    frame_window = analysis_frame_window(
        AnalysisWindow(
            start_seconds=start_seconds,
            end_seconds=start_seconds + selected_duration,
        ),
        fps=fps,
        max_duration_seconds=MAX_ANALYSIS_SECONDS,
    )
    max_frames = frame_window.frame_count
    start_frame = frame_window.start_frame
    if start_frame:
        cap.set(cv2.CAP_PROP_POS_FRAMES, start_frame)

    sampled_frames = 0
    detected_frames = 0
    valid_frames = 0
    frame_measurements: list[dict] = []
    side_landmark_frames: list[dict] = []
    rear_landmark_frames: list[dict] = []
    frame_index = 0
    image_width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH) or 0)
    image_height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT) or 0)
    side_camera_calibration = (
        estimate_camera_roll(video_path)
        if normalized_view == "side"
        else {}
    )

    calculate_measurements = (
        calculate_side_frame_measurements
        if normalized_view == "side"
        else calculate_rear_frame_measurements
    )

    try:
        with create_pose_landmarker(normalized_view) as landmarker:
            while True:
                success, frame = cap.read()
                if not success:
                    break
                # 分析使用者實際選取的完整片段；裁切驗證已限制為最多 30 秒。
                if frame_index >= max_frames:
                    break

                if frame_index % sample_every != 0:
                    frame_index += 1
                    continue

                sampled_frames += 1
                timestamp_ms = int(frame_index / fps * 1000)
                pose_landmarks = detect_pose_for_frame(
                    landmarker,
                    frame,
                    timestamp_ms,
                    normalized_view,
                )

                if normalized_view == "side":
                    side_landmark_frames.append(
                        build_side_landmark_frame(
                            pose_landmarks,
                            frame_index=frame_index,
                            timestamp_ms=timestamp_ms,
                        )
                        if pose_landmarks is not None
                        else {
                            "frame_index": frame_index,
                            "timestamp_ms": timestamp_ms,
                            "landmarks": [],
                        }
                    )
                else:
                    rear_landmark_frames.append(
                        build_rear_landmark_frame(
                            pose_landmarks,
                            frame_index=frame_index,
                            timestamp_ms=timestamp_ms,
                        )
                        if pose_landmarks is not None
                        else {
                            "frame_index": frame_index,
                            "timestamp_ms": timestamp_ms,
                            "landmarks": [],
                        }
                    )

                if pose_landmarks is not None:
                    detected_frames += 1
                    image_height, image_width = frame.shape[:2]
                    measurements = calculate_measurements(
                        pose_landmarks,
                        image_width=image_width,
                        image_height=image_height,
                    )
                    if measurements is not None:
                        valid_frames += 1
                        frame_measurements.append(measurements)

                frame_index += 1
    finally:
        cap.release()

    if sampled_frames == 0:
        raise ValueError(f"影片沒有可處理的畫面：{video_path}")

    if normalized_view == "side":
        # Preserve side-view aggregation: detection rate uses frames
        # with a detected pose; metric averages use valid measurement frames.
        stats = calculate_side_video_stats(
            sampled_frames=sampled_frames,
            detected_frames=detected_frames,
            frame_measurements=frame_measurements,
        )
        side_payload = {
            "video_id": video_path.stem,
            "fps": fps,
            "width": image_width,
            "height": image_height,
            "frames": side_landmark_frames,
            **side_camera_calibration,
        }
        side_analysis = analyze_side_landmarks(
            side_payload,
            running_direction=running_direction,
        )
        return {
            "sampled_frames": sampled_frames,
            "detected_frames": detected_frames,
            "valid_frames": valid_frames,
            "running_metrics": {
                **side_analysis["metrics"],
                "form_score": side_analysis["form_score"],
            },
            "running_direction": side_analysis["running_direction"],
            **stats,
        }

    rear_summary = calculate_rear_video_stats(
        sampled_frames=sampled_frames,
        valid_frames=valid_frames,
        frame_measurements=frame_measurements,
    )
    rear_payload = {
        "video_id": video_path.stem,
        "fps": fps,
        "view": "rear",
        "frames": rear_landmark_frames,
    }
    rear_analysis = analyze_posterior_landmarks(rear_payload)
    rear_summary["running_metrics"] = {
        **rear_analysis["metrics"],
        "form_score": rear_analysis["form_score"],
    }
    return rear_summary


def _evaluate_summary(summary: dict, rules: tuple[GateRule, ...]) -> list[dict]:
    failures = []
    for rule in rules:
        value = float(summary[rule.name])
        direction = None
        message = ""

        if rule.minimum is not None and value < rule.minimum:
            direction = "too_low"
            message = rule.message_too_low
        elif rule.maximum is not None:
            if rule.maximum_inclusive:
                failed_maximum = value > rule.maximum
            else:
                failed_maximum = value >= rule.maximum
            if failed_maximum:
                direction = "too_high"
                message = rule.message_too_high

        if direction is None:
            continue

        failures.append(
            {
                "code": f"{rule.name}_{direction}",
                "metric": rule.name,
                "direction": direction,
                "value": round(value, 4),
                "expected": rule.expected_text(),
                "message": message,
            }
        )

    return failures


def _serialize_thresholds(rules: tuple[GateRule, ...]) -> dict:
    return {
        rule.name: {
            "min": rule.minimum,
            "max": rule.maximum,
            "max_inclusive": rule.maximum_inclusive,
            "formula": rule.formula,
        }
        for rule in rules
    }


def build_gate_result(view: str, summary: dict) -> dict:
    """Build the stable JSON-ready contract from an already computed summary."""

    normalized_view = normalize_view(view)
    rules = get_rules(normalized_view)
    failures = _evaluate_summary(summary, rules)
    gate_passed = not failures
    view_label = VIEW_LABELS[normalized_view]

    if gate_passed:
        message = f"影片已通過{view_label}拍攝門檻，可以進行後續跑姿分析。"
        next_action = {
            "type": "continue_analysis",
            "message": "直接進行跑姿分析。",
            "options": [],
        }
    else:
        message = (
            f"影片未通過{view_label}拍攝門檻，請查看原因後選擇重新拍攝，"
            "或接受分析可能較不準確並繼續。"
        )
        next_action = {
            "type": "ask_user",
            "message": "請選擇重新拍攝或仍要繼續分析。",
            "options": [
                {"value": "retake", "label": "重新拍攝"},
                {"value": "continue", "label": "仍要繼續"},
            ],
        }

    return {
        "status": "passed" if gate_passed else "needs_user_decision",
        "view": normalized_view,
        "view_label": view_label,
        "gate_passed": gate_passed,
        # Keep "usable" for compatibility with the existing checker scripts.
        "usable": gate_passed,
        "requires_user_decision": not gate_passed,
        "message": message,
        "failed_checks": [failure["code"] for failure in failures],
        "failures": failures,
        "summary": summary,
        "settings": {
            "sample_every_n_frames": get_sample_every_n_frames(normalized_view),
            "aggregation": "sampled_video_summary",
        },
        "thresholds": _serialize_thresholds(rules),
        "next_action": next_action,
    }


def check_video(video_path: str | Path, view: str) -> dict:
    """Backend entry point for checking one uploaded video."""

    path = Path(video_path).expanduser().resolve()
    if not path.is_file():
        raise FileNotFoundError(f"找不到影片檔案：{path}")

    normalized_view = normalize_view(view)
    _require_model_asset(normalized_view)

    summary = _extract_video_summary(path, normalized_view)
    result = build_gate_result(normalized_view, summary)
    result["video_path"] = str(path)
    return result


def analyze_video(
    video_path: str | Path,
    view: str,
    analysis_window: AnalysisWindow | None = None,
    *,
    running_direction: str | None = None,
) -> dict:
    """分析完整選取片段（最多 30 秒），回傳所選視角的正式跑姿指標。"""
    path = Path(video_path).expanduser().resolve()
    if not path.is_file():
        raise FileNotFoundError(f"找不到影片檔案：{path}")
    normalized_view = normalize_view(view)
    _require_model_asset(normalized_view)

    summary = _extract_video_summary(
        path,
        normalized_view,
        analysis_window=analysis_window,
        running_direction=running_direction,
    )
    return summary["running_metrics"]


def analyze_video_with_capture_view(
    video_path: str | Path,
    view: str,
    analysis_window: AnalysisWindow | None = None,
    facing: str | None = None,
) -> dict:
    """Analyze one request while preserving its capture-view workflow state."""

    normalized_view = normalize_view(view)
    if normalized_view == "auto":
        path = Path(video_path).expanduser().resolve()
        if not path.is_file():
            raise FileNotFoundError(f"找不到影片檔案：{path}")

        side_summary = _extract_video_summary(
            path,
            "side",
            analysis_window=analysis_window,
        )
        resolution = resolve_capture_view(side_summary)
        if resolution["status"] != "resolved":
            return {
                "status": "needs_view_selection",
                "capture_view_resolution": resolution,
            }

        resolved_view = str(resolution["resolved_view"])
        metrics = (
            side_summary["running_metrics"]
            if resolved_view == "side"
            else _extract_video_summary(
                path,
                "rear",
                analysis_window=analysis_window,
            )["running_metrics"]
        )
        return {
            "status": "completed",
            "view": resolved_view,
            "facing": resolution["facing"],
            "direction": resolution["direction"],
            "metrics": metrics,
            "capture_view_resolution": resolution,
        }

    manual_view = resolve_manual_capture_view(normalized_view, facing)
    metrics = analyze_video(
        video_path,
        manual_view["view"],
        analysis_window,
        running_direction=manual_view["running_direction"],
    )
    return {
        "status": "completed",
        "view": manual_view["view"],
        "facing": manual_view["facing"],
        "direction": manual_view["direction"],
        "metrics": metrics,
        "capture_view_resolution": None,
    }


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Run the unified side/rear MediaPipe video gate."
    )
    parser.add_argument(
        "--view",
        required=True,
        help="Camera view: side/rear (also accepts 正側方/正後方).",
    )
    parser.add_argument("--video", required=True, type=Path, help="Input video path.")
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    try:
        result = check_video(args.video, args.view)
    except Exception as exc:
        result = {
            "status": "error",
            "error": {
                "code": "video_gate_failed",
                "message": str(exc),
            },
        }
        print(json.dumps(result, ensure_ascii=False, indent=2))
        return 1

    print(json.dumps(result, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
