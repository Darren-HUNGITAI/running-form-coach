"""Create a playable pose-landmark visualization for one analysis window."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

import cv2
from mediapipe.tasks.python import vision

from pose_video_gate import (
    MAX_ANALYSIS_SECONDS,
    create_pose_landmarker,
    detect_pose_for_frame,
    get_landmark_presence,
    get_landmark_visibility,
    normalize_view,
)
from video_trim import AnalysisWindow, analysis_frame_window


_MIN_LANDMARK_CONFIDENCE = 0.5
_SKELETON_COLOR = (198, 159, 0)
_LANDMARK_COLOR = (255, 255, 255)
_POSE_CONNECTIONS = tuple(
    (connection.start, connection.end)
    for connection in vision.PoseLandmarksConnections.POSE_LANDMARKS
)


@dataclass(frozen=True)
class AnalysisVisualizationClip:
    path: Path
    frame_count: int
    fps: float

    @property
    def duration_seconds(self) -> float:
        return self.frame_count / self.fps


def _visible_point(landmarks, index: int, width: int, height: int):
    landmark = landmarks[index]
    if (
        get_landmark_visibility(landmark) < _MIN_LANDMARK_CONFIDENCE
        or get_landmark_presence(landmark) < _MIN_LANDMARK_CONFIDENCE
    ):
        return None

    x = float(landmark.x)
    y = float(landmark.y)
    if not 0 <= x <= 1 or not 0 <= y <= 1:
        return None
    return (int(round(x * (width - 1))), int(round(y * (height - 1))))


def _draw_pose_overlay(frame, landmarks) -> None:
    if not landmarks:
        return

    height, width = frame.shape[:2]
    points = {
        index: _visible_point(landmarks, index, width, height)
        for index in range(len(landmarks))
    }
    for start, end in _POSE_CONNECTIONS:
        start_point = points.get(start)
        end_point = points.get(end)
        if start_point is not None and end_point is not None:
            cv2.line(
                frame,
                start_point,
                end_point,
                _SKELETON_COLOR,
                2,
                cv2.LINE_AA,
            )
    for point in points.values():
        if point is not None:
            cv2.circle(frame, point, 3, _LANDMARK_COLOR, -1, cv2.LINE_AA)


def create_analysis_visualization_clip(
    video_path: str | Path,
    view: str,
    analysis_window: AnalysisWindow,
    output_path: str | Path,
) -> AnalysisVisualizationClip:
    """Render the same selected frames used by analysis with pose landmarks."""

    source = Path(video_path).expanduser().resolve()
    output = Path(output_path).expanduser().resolve()
    normalized_view = normalize_view(view)
    capture = cv2.VideoCapture(str(source))
    if not capture.isOpened():
        raise ValueError(f"無法開啟影片：{source}")

    writer = None
    frame_count = 0
    rendering_completed = False
    try:
        fps = float(capture.get(cv2.CAP_PROP_FPS))
        if fps <= 0:
            fps = 30.0
        width = int(capture.get(cv2.CAP_PROP_FRAME_WIDTH) or 0)
        height = int(capture.get(cv2.CAP_PROP_FRAME_HEIGHT) or 0)
        if width <= 0 or height <= 0:
            raise ValueError("無法取得影片尺寸，請改用標準 MP4/MOV 影片重新上傳。")

        frame_window = analysis_frame_window(
            analysis_window,
            fps=fps,
            max_duration_seconds=MAX_ANALYSIS_SECONDS,
        )
        capture.set(cv2.CAP_PROP_POS_FRAMES, frame_window.start_frame)
        max_frames = frame_window.frame_count

        output.parent.mkdir(parents=True, exist_ok=True)
        writer = cv2.VideoWriter(
            str(output),
            cv2.VideoWriter_fourcc(*"mp4v"),
            fps,
            (width, height),
        )
        if not writer.isOpened():
            raise ValueError("無法建立分析視覺化影片。")

        with create_pose_landmarker(normalized_view) as landmarker:
            while frame_count < max_frames:
                success, frame = capture.read()
                if not success:
                    break
                timestamp_ms = int(frame_count / fps * 1000)
                landmarks = detect_pose_for_frame(
                    landmarker,
                    frame,
                    timestamp_ms,
                    normalized_view,
                )
                _draw_pose_overlay(frame, landmarks)
                writer.write(frame)
                frame_count += 1
        rendering_completed = True
    finally:
        capture.release()
        if writer is not None:
            writer.release()
        if not rendering_completed:
            output.unlink(missing_ok=True)

    if frame_count == 0:
        output.unlink(missing_ok=True)
        raise ValueError(f"影片沒有可輸出的分析畫面：{source}")

    return AnalysisVisualizationClip(
        path=output,
        frame_count=frame_count,
        fps=fps,
    )
