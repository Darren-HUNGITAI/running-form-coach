import math
import unittest

from running_metrics.metrics.trunk_forward_lean import compute_trunk_forward_lean


def _point(name, x, y):
    return {
        "name": name,
        "x": x,
        "y": y,
        "z": 0.0,
        "visibility": 1.0,
    }


def _foot_position(frame_index, offset=0):
    phase = (frame_index + offset) % 20
    if phase <= 6:
        return 0.25 + 0.025 * phase, 0.60
    if phase == 7:
        return 0.45, 0.65
    if phase == 8:
        return 0.475, 0.72
    if phase == 9:
        return 0.50, 0.82
    if phase <= 14:
        return 0.50 - 0.025 * (phase - 9), 0.85
    if phase == 15:
        return 0.40, 0.80
    if phase == 16:
        return 0.38, 0.72
    if phase == 17:
        return 0.36, 0.64
    if phase == 18:
        return 0.34, 0.60
    return 0.30, 0.60


def _trunk_payload(center_angle_deg, near_angle_deg):
    hip_x = 0.50
    hip_y = 0.60
    shoulder_y = 0.30
    trunk_height = hip_y - shoulder_y
    center_shoulder_x = hip_x + math.tan(math.radians(center_angle_deg)) * trunk_height
    near_shoulder_x = hip_x + math.tan(math.radians(near_angle_deg)) * trunk_height
    far_shoulder_x = 2 * center_shoulder_x - near_shoulder_x
    frames = []
    for frame_index in range(70):
        right_x, right_y = _foot_position(frame_index)
        left_x, left_y = _foot_position(frame_index, offset=10)
        landmarks = [
            _point("left_hip", hip_x, hip_y),
            _point("right_hip", hip_x, hip_y),
            _point("left_shoulder", far_shoulder_x, shoulder_y),
            _point("right_shoulder", near_shoulder_x, shoulder_y),
            _point("right_ankle", right_x, right_y),
            _point("right_heel", right_x, right_y),
            _point("right_foot_index", right_x, right_y),
            _point("left_ankle", left_x, left_y),
            _point("left_heel", left_x, left_y),
            _point("left_foot_index", left_x, left_y),
        ]
        frames.append(
            {
                "frame_index": frame_index,
                "timestamp_ms": round(frame_index * 1000 / 30),
                "landmarks": landmarks,
            }
        )
    return {
        "video_id": "trunk-midpoint-selection",
        "fps": 30.0,
        "width": 1000,
        "height": 1000,
        "frames": frames,
    }


class TrunkForwardLeanMetricTests(unittest.TestCase):
    def test_uses_shoulder_and_hip_midpoints_without_reference_seeking(self):
        result = compute_trunk_forward_lean(
            _trunk_payload(center_angle_deg=18.0, near_angle_deg=8.0),
            running_direction="left_to_right",
            side_leg="right",
        )

        self.assertEqual(
            (
                round(result["value"]["forward_trunk_lean_deg"], 1),
                result["value"]["selected_method"],
            ),
            (18.0, "shoulder_hip_centers"),
        )

    def test_midpoint_result_does_not_require_camera_near_diagnostic_angle(self):
        payload = _trunk_payload(center_angle_deg=18.0, near_angle_deg=8.0)
        for frame in payload["frames"]:
            landmarks = {point["name"]: point for point in frame["landmarks"]}
            landmarks["right_shoulder"].update(
                x=landmarks["right_hip"]["x"],
                y=landmarks["right_hip"]["y"],
            )

        result = compute_trunk_forward_lean(
            payload,
            running_direction="left_to_right",
            side_leg="right",
        )

        self.assertEqual(result["status"], "ok")
        self.assertEqual(result["value"]["selected_method"], "shoulder_hip_centers")
        self.assertIsNone(result["value"]["camera_near_max_forward_trunk_lean_deg"])


if __name__ == "__main__":
    unittest.main()
