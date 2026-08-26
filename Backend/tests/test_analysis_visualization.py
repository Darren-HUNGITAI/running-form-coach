import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

import cv2
import numpy as np

from analysis_visualization import create_analysis_visualization_clip
from video_trim import AnalysisWindow


class _FakeLandmarker:
    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc, traceback):
        return False


def _visible_pose():
    return [
        SimpleNamespace(
            x=0.10 + (index % 6) * 0.15,
            y=0.10 + (index // 6) * 0.14,
            visibility=1.0,
            presence=1.0,
        )
        for index in range(33)
    ]


class AnalysisVisualizationClipTests(unittest.TestCase):
    def test_clip_uses_the_full_thirty_second_selected_window(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "thirty-seconds.avi"
            output = root / "analysis.mp4"
            writer = cv2.VideoWriter(
                str(source),
                cv2.VideoWriter_fourcc(*"MJPG"),
                10,
                (32, 32),
            )
            self.assertTrue(writer.isOpened())
            for _ in range(300):
                writer.write(np.zeros((32, 32, 3), dtype=np.uint8))
            writer.release()

            with (
                patch(
                    "analysis_visualization.create_pose_landmarker",
                    return_value=_FakeLandmarker(),
                ),
                patch(
                    "analysis_visualization.detect_pose_for_frame",
                    return_value=_visible_pose(),
                ),
            ):
                clip = create_analysis_visualization_clip(
                    source,
                    "side",
                    AnalysisWindow(start_seconds=0, end_seconds=30),
                    output,
                )

            self.assertEqual(clip.frame_count, 300)
            self.assertAlmostEqual(clip.duration_seconds, 30)

    def test_clip_contains_only_the_selected_frames_with_pose_overlay(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source.avi"
            output = root / "analysis.mp4"
            writer = cv2.VideoWriter(
                str(source),
                cv2.VideoWriter_fourcc(*"MJPG"),
                10,
                (96, 64),
            )
            self.assertTrue(writer.isOpened())
            for _ in range(10):
                writer.write(np.zeros((64, 96, 3), dtype=np.uint8))
            writer.release()

            with (
                patch(
                    "analysis_visualization.create_pose_landmarker",
                    return_value=_FakeLandmarker(),
                ),
                patch(
                    "analysis_visualization.detect_pose_for_frame",
                    return_value=_visible_pose(),
                ),
            ):
                clip = create_analysis_visualization_clip(
                    source,
                    "side",
                    AnalysisWindow(start_seconds=0.25, end_seconds=0.75),
                    output,
                )

            capture = cv2.VideoCapture(str(output))
            frames = []
            while True:
                success, frame = capture.read()
                if not success:
                    break
                frames.append(frame)
            capture.release()

            self.assertEqual(clip.frame_count, 5)
            self.assertAlmostEqual(clip.duration_seconds, 0.5)
            self.assertEqual(len(frames), 5)
            self.assertTrue(all(np.count_nonzero(frame) > 0 for frame in frames))


if __name__ == "__main__":
    unittest.main()
