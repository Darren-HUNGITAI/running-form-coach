import math
import unittest

from posterior_running_metrics import (
    POSTERIOR_ENVELOPE_VERSION,
    analyze_pelvic_drop,
    analyze_posterior_landmarks,
    analyze_trunk_rotation,
    interpret_pelvic_drop_samples,
)
from pose_video_gate import (
    build_rear_landmark_frame,
)


def _point(name, x, y, visibility=1.0):
    return {
        "name": name,
        "x": x,
        "y": y,
        "z": 0.0,
        "visibility": visibility,
    }


def _trunk_frame(frame_index, target_score=0.0, visible=True):
    diagonal_1 = math.hypot(0.2, 0.4)
    diagonal_2 = diagonal_1 * (1 + target_score) / (1 - target_score)
    opposite_horizontal = math.sqrt(diagonal_2**2 - 0.4**2)
    visibility = 1.0 if visible else 0.1
    return {
        "frame_index": frame_index,
        "timestamp_ms": frame_index * 1000 / 30,
        "landmarks": [
            _point("left_shoulder", 0.4, 0.2, visibility),
            _point("right_shoulder", 0.4 + opposite_horizontal, 0.2, visibility),
            _point("left_hip", 0.4, 0.6, visibility),
            _point("right_hip", 0.6, 0.6, visibility),
        ],
    }


def _payload(frames):
    return {
        "video_id": "synthetic-rear",
        "fps": 30.0,
        "view": "rear",
        "frames": frames,
    }


def _running_gait_payload(frame_count=120):
    frames = []
    for frame_index in range(frame_count):
        left_foot_y = 0.82 + 0.08 * math.cos(
            2 * math.pi * frame_index / 20
        )
        right_foot_y = 0.82 + 0.08 * math.cos(
            2 * math.pi * (frame_index - 10) / 20
        )
        landmarks = [
            _point("left_shoulder", 0.4, 0.25),
            _point("right_shoulder", 0.6, 0.25),
            _point("left_hip", 0.4, 0.5),
            _point("right_hip", 0.6, 0.52),
        ]
        for side, x, foot_y in (
            ("left", 0.4, left_foot_y),
            ("right", 0.6, right_foot_y),
        ):
            landmarks.extend(
                [
                    _point(f"{side}_heel", x, foot_y),
                    _point(f"{side}_ankle", x, foot_y),
                    _point(f"{side}_foot_index", x, foot_y),
                ]
            )
        frames.append(
            {
                "frame_index": frame_index,
                "timestamp_ms": frame_index * 1000 / 30,
                "landmarks": landmarks,
            }
        )
    return _payload(frames)


def _set_landmark_visibility(payload, names, visibility, frame_indexes=None):
    selected_frames = (
        set(range(len(payload["frames"])))
        if frame_indexes is None
        else set(frame_indexes)
    )
    for position, frame in enumerate(payload["frames"]):
        if position not in selected_frames:
            continue
        for point in frame["landmarks"]:
            if point["name"] in names:
                point["visibility"] = visibility
    return payload


class PosteriorMetricContractTests(unittest.TestCase):
    def test_mediapipe_adapter_preserves_canonical_landmark_ids(self):
        point = type(
            "Point",
            (),
            {
                "x": 0.5,
                "y": 0.5,
                "z": 0.0,
                "visibility": 1.0,
                "presence": 1.0,
            },
        )()
        frame = build_rear_landmark_frame(
            [point for _ in range(33)],
            frame_index=12,
            timestamp_ms=400,
        )

        self.assertEqual(
            {item["id"] for item in frame["landmarks"]},
            {11, 12, 23, 24, 27, 28, 29, 30, 31, 32},
        )

    def test_landmark_seam_returns_status_aware_app_envelope(self):
        result = analyze_posterior_landmarks(
            _payload([_trunk_frame(index) for index in range(10)]),
            preprocess=False,
        )

        self.assertEqual(
            result["algorithm_version"],
            POSTERIOR_ENVELOPE_VERSION,
        )
        self.assertEqual(
            set(result["metrics"]),
            {"骨盆傾斜", "軀幹旋轉"},
        )
        self.assertEqual(
            (
                result["form_score"]["status"],
                result["form_score"]["value"],
                result["form_score"]["score_coverage"],
            ),
            ("insufficient_data", None, 50),
        )
        self.assertEqual(
            result["form_score"]["algorithm_version"],
            "public-demo-v1",
        )
        pelvic = result["metrics"]["骨盆傾斜"]
        self.assertEqual(pelvic["title"], "骨盆傾斜")
        self.assertEqual(pelvic["metric_id"], "pelvic_tilt")
        self.assertEqual(pelvic["status"], "insufficient_data")
        self.assertIsNone(pelvic["value"])
        self.assertIn("unit", pelvic)
        self.assertIn("confidence", pelvic)
        self.assertIn("warnings", pelvic)
        self.assertIn("diagnostics", pelvic)

    def test_pelvic_metric_overrides_conflicting_view_metadata(self):
        payload = _running_gait_payload(frame_count=300)
        payload["video_id"] = "09"
        payload["view"] = "side"

        result = analyze_posterior_landmarks(payload)
        pelvic = result["metrics"]["骨盆傾斜"]
        trunk = result["metrics"]["軀幹旋轉"]

        self.assertEqual(result["algorithm_version"], "public-demo-v1")
        self.assertEqual(pelvic["algorithm_version"], "public-demo-v1")
        self.assertEqual(trunk["algorithm_version"], "public-demo-v1")
        self.assertEqual(
            pelvic["diagnostics"]["event_detector_view"],
            "rear_forced_by_pelvic_api",
        )
        self.assertEqual(
            pelvic["diagnostics"]["direction_basis"],
            "mediapipe_anatomical_left_right",
        )
        self.assertIn(pelvic["status"], {"normal", "warning"})
        self.assertGreaterEqual(pelvic["diagnostics"]["sample_count"], 7)
        self.assertGreaterEqual(
            min(pelvic["diagnostics"]["stance_side_sample_counts"].values()),
            3,
        )

    def test_trunk_score_uses_public_demo_threshold_boundaries(self):
        cases = (
            (0.0, "normal"),
            (0.099, "normal"),
            (0.10, "warning"),
            (0.199, "warning"),
            (0.20, "critical"),
        )
        for target_score, expected_status in cases:
            with self.subTest(target_score=target_score):
                result = analyze_trunk_rotation(
                    _payload(
                        [_trunk_frame(index, target_score) for index in range(10)]
                    ),
                    preprocess=False,
                )
                self.assertAlmostEqual(result["value"], target_score, places=6)
                self.assertEqual(result["status"], expected_status)
                self.assertEqual(result["unit"], "normalized_score")
                self.assertIsNone(result["direction"])

    def test_trunk_requires_eighty_five_percent_valid_frames(self):
        frames = [
            _trunk_frame(index, 0.1, visible=index < 8) for index in range(10)
        ]
        result = analyze_trunk_rotation(_payload(frames), preprocess=False)

        self.assertEqual(result["status"], "insufficient_data")
        self.assertIsNone(result["value"])
        self.assertEqual(result["diagnostics"]["valid_frame_ratio"], 0.8)
        self.assertEqual(
            result["diagnostics"]["minimum_valid_frame_ratio"],
            0.85,
        )

    def test_trunk_rejects_frames_missing_one_required_landmark(self):
        frames = []
        for index in range(10):
            frame = _trunk_frame(index, 0.1)
            frame["landmarks"] = [
                point
                for point in frame["landmarks"]
                if point["name"] != "right_shoulder"
            ]
            frames.append(frame)

        result = analyze_trunk_rotation(_payload(frames), preprocess=False)

        self.assertEqual(result["status"], "insufficient_data")
        self.assertIsNone(result["value"])
        self.assertEqual(result["diagnostics"]["valid_frame_ratio"], 0.0)

    def test_trunk_diagnostics_use_direction_neutral_band(self):
        result = analyze_trunk_rotation(
            _payload([_trunk_frame(index, 0.015) for index in range(10)]),
            preprocess=False,
        )

        self.assertEqual(
            result["diagnostics"]["pattern_balance"],
            "negative_dominant",
        )

    def test_pelvic_side_median_difference_and_attention_rules(self):
        normal = [
            {
                "stance_side": side,
                "contralateral_drop_deg": value,
                "confidence": 1.0,
            }
            for side, value in (
                ("left", 5.0),
                ("right", 4.0),
                ("left", 5.2),
                ("right", 4.2),
                ("left", 4.8),
                ("right", 3.8),
                ("left", 5.0),
                ("right", 4.0),
            )
        ]
        result = interpret_pelvic_drop_samples(normal)
        self.assertEqual(result["status"], "normal")
        self.assertAlmostEqual(result["value"], 1.0)

        asymmetric = [
            {**sample, "contralateral_drop_deg": 8.0}
            if sample["stance_side"] == "left"
            else sample
            for sample in normal
        ]
        result = interpret_pelvic_drop_samples(asymmetric)
        self.assertEqual(result["status"], "warning")
        self.assertGreater(result["value"], 3.0)
        self.assertEqual(result["stance_side"], "left")
        self.assertEqual(result["affected_side"], "right")
        self.assertEqual(result["direction"], "right_lower")

        persistent = [
            {
                "stance_side": "left" if index % 2 == 0 else "right",
                "contralateral_drop_deg": 8.0 if index < 7 else 7.0,
                "confidence": 1.0,
            }
            for index in range(10)
        ]
        result = interpret_pelvic_drop_samples(persistent)
        self.assertEqual(result["status"], "warning")
        self.assertEqual(
            result["diagnostics"]["persistence_above_attention"],
            0.7,
        )

    def test_pelvic_requires_seven_samples_and_both_stance_sides(self):
        too_few = [
            {
                "stance_side": "left" if index % 2 == 0 else "right",
                "contralateral_drop_deg": 5.0,
                "confidence": 1.0,
            }
            for index in range(6)
        ]
        one_side = [
            {
                "stance_side": "left",
                "contralateral_drop_deg": 5.0,
                "confidence": 1.0,
            }
            for _ in range(7)
        ]
        only_two_right_stances = [
            {
                "stance_side": "right" if index < 2 else "left",
                "contralateral_drop_deg": 5.0,
                "confidence": 1.0,
            }
            for index in range(7)
        ]

        for samples in (too_few, one_side, only_two_right_stances):
            result = interpret_pelvic_drop_samples(samples)
            self.assertEqual(result["status"], "insufficient_data")
            self.assertIsNone(result["value"])
            self.assertEqual(
                result["diagnostics"]["minimum_required_per_side"],
                3,
            )
            self.assertIsNone(
                result["diagnostics"]["median_contralateral_drop_deg"]
            )
            self.assertEqual(
                result["diagnostics"]["stance_side_medians_deg"],
                {},
            )
            self.assertIsNone(
                result["diagnostics"]["persistence_above_attention"]
            )

    def test_pelvic_accepts_schema_valid_landmarks_with_ids_only(self):
        landmark_ids = {
            "left_shoulder": 11,
            "right_shoulder": 12,
            "left_hip": 23,
            "right_hip": 24,
            "left_ankle": 27,
            "right_ankle": 28,
            "left_heel": 29,
            "right_heel": 30,
            "left_foot_index": 31,
            "right_foot_index": 32,
        }
        payload = _running_gait_payload(frame_count=140)
        for frame in payload["frames"]:
            for point in frame["landmarks"]:
                point["id"] = landmark_ids[point.pop("name")]

        result = analyze_pelvic_drop(payload)

        self.assertNotEqual(result["status"], "insufficient_data")
        self.assertGreaterEqual(result["diagnostics"]["sample_count"], 7)

    def test_pelvic_analysis_uses_detected_bilateral_stance_midpoints(self):
        result = analyze_pelvic_drop(
            _running_gait_payload(),
            preprocess=False,
        )

        self.assertEqual(result["status"], "warning")
        self.assertEqual(result["diagnostics"]["sample_count"], 8)
        self.assertEqual(
            result["diagnostics"]["stance_side_sample_counts"],
            {"left": 4, "right": 4},
        )
        self.assertEqual(
            result["diagnostics"]["timing_method_counts"],
            {"timestamp_midpoint": 8, "frame_midpoint_fallback": 0},
        )
        self.assertAlmostEqual(result["value"], 11.421186274999299)

    def test_pelvic_timing_falls_back_to_frame_index_and_fps(self):
        payload = _running_gait_payload()
        for frame in payload["frames"]:
            frame.pop("timestamp_ms", None)

        result = analyze_pelvic_drop(payload, preprocess=False)

        self.assertEqual(result["status"], "warning")
        self.assertGreaterEqual(result["diagnostics"]["sample_count"], 7)
        self.assertGreaterEqual(
            min(result["diagnostics"]["stance_side_sample_counts"].values()),
            3,
        )

    def test_pelvic_contact_signal_accepts_ankle_and_one_distal_landmark(self):
        payload = _set_landmark_visibility(
            _running_gait_payload(),
            {"left_foot_index", "right_foot_index"},
            0.1,
        )

        result = analyze_pelvic_drop(payload, preprocess=False)

        self.assertNotEqual(result["status"], "insufficient_data")
        self.assertGreaterEqual(result["diagnostics"]["sample_count"], 7)

    def test_pelvic_contact_signal_rejects_distal_points_without_ankle(self):
        payload = _set_landmark_visibility(
            _running_gait_payload(),
            {"left_ankle", "right_ankle"},
            0.1,
        )

        result = analyze_pelvic_drop(payload, preprocess=False)

        self.assertEqual(result["status"], "insufficient_data")
        self.assertIsNone(result["value"])
        self.assertEqual(result["diagnostics"]["sample_count"], 0)

    def test_pelvic_uses_valid_stance_samples_instead_of_whole_clip_foot_coverage(self):
        payload = _running_gait_payload()
        invalid_frames = range(19)
        payload = _set_landmark_visibility(
            payload,
            {"right_heel", "right_foot_index"},
            0.1,
            invalid_frames,
        )

        result = analyze_pelvic_drop(payload, preprocess=False)

        self.assertEqual(result["status"], "warning")
        self.assertAlmostEqual(result["value"], 11.421186274999299)
        self.assertEqual(result["diagnostics"]["sample_count"], 7)
        self.assertEqual(
            result["diagnostics"]["stance_side_sample_counts"],
            {"left": 4, "right": 3},
        )


if __name__ == "__main__":
    unittest.main()
