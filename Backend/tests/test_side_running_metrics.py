import unittest
from unittest.mock import patch

from pose_video_gate import build_side_landmark_frame
from side_running_metrics import ALGORITHM_VERSION, analyze_side_landmarks


def _metric_result(value_key, value, confidence=0.9):
    return {
        "status": "ok",
        "value": {value_key: value},
        "quality": {"confidence": confidence},
        "events": {},
        "warnings": [],
    }


class SideMetricContractTests(unittest.TestCase):
    def setUp(self):
        self.payload = {
            "video_id": "synthetic-side",
            "fps": 30.0,
            "width": 1920,
            "height": 1080,
            "frames": [],
        }
        self.near_leg = {"side": "right", "uncertain": False}
        self.direction = {
            "direction": "right_to_left",
            "uncertain": False,
            "reason": "pose and foot motion agree",
            "pose": {"direction": "right_to_left", "uncertain": False},
            "foot_motion": {
                "direction": "right_to_left",
                "uncertain": False,
            },
        }

    def _common_patches(self):
        return (
            patch("side_running_metrics.clean_landmark_payload", return_value=self.payload),
            patch("side_running_metrics.select_near_leg", return_value=self.near_leg),
            patch(
                "side_running_metrics.resolve_verified_running_direction",
                return_value=self.direction,
            ),
            patch(
                "side_running_metrics.compute_knee_flexion",
                return_value=_metric_result("mean_knee_flexion_deg", 47.5),
            ),
            patch(
                "side_running_metrics.compute_cadence",
                return_value=_metric_result(
                    "estimated_cadence_spm",
                    171.2,
                )
                | {"value": {
                    "estimated_cadence_spm": 171.2,
                    "cadence_sequence_confidence": 0.88,
                }},
            ),
            patch(
                "side_running_metrics.compute_vertical_oscillation",
                return_value=_metric_result(
                    "normalized_vertical_oscillation",
                    0.083,
                ),
            ),
        )

    def test_reports_insufficient_form_score_when_no_metric_is_available(self):
        result = analyze_side_landmarks(self.payload, preprocess=False)

        self.assertEqual(
            (
                result["form_score"]["status"],
                result["form_score"]["value"],
                result["form_score"]["score_coverage"],
            ),
            ("insufficient_data", None, 0),
        )

    def test_returns_five_snapshot_metrics_with_backend_form_score(self):
        common = self._common_patches()
        with (
            common[0],
            common[1],
            common[2],
            common[3],
            common[4],
            common[5],
            patch(
                "side_running_metrics.compute_trunk_forward_lean",
                return_value=_metric_result("forward_trunk_lean_deg", 8.4),
            ),
            patch(
                "side_running_metrics.detect_foot_strike_frames",
                return_value=[12, 34],
            ),
            patch(
                "side_running_metrics.compute_overstride",
                return_value=_metric_result("max_normalized_overstride", 0.127)
                | {
                    "warnings": [
                        "Synthetic demo thresholds are non-clinical and require independent validation."
                    ]
                },
            ),
        ):
            result = analyze_side_landmarks(self.payload)

        self.assertEqual(result["algorithm_version"], ALGORITHM_VERSION)
        self.assertEqual(
            set(result["metrics"]),
            {
                "膝關節屈曲度",
                "軀幹前傾角度",
                "步頻",
                "過度跨步",
                "垂直振幅",
            },
        )
        self.assertNotIn("脛骨傾斜角", result["metrics"])
        self.assertEqual(
            (
                result["form_score"]["status"],
                result["form_score"]["value"],
                result["form_score"]["score_coverage"],
            ),
            ("ok", 100.0, 100),
        )
        self.assertEqual(result["metrics"]["膝關節屈曲度"]["value"], 47.5)
        self.assertEqual(result["metrics"]["過度跨步"]["value"], 0.127)
        self.assertEqual(result["metrics"]["過度跨步"]["warnings"], [])
        self.assertEqual(
            result["metrics"]["垂直振幅"]["unit"],
            "normalized_score",
        )
        expected_names = {
            "膝關節屈曲度": "Knee Flexion",
            "軀幹前傾角度": "Trunk Forward Lean Angle",
            "步頻": "Cadence",
            "過度跨步": "Overstride",
            "垂直振幅": "Vertical Oscillation",
        }
        for name_zh, name_en in expected_names.items():
            metric = result["metrics"][name_zh]
            self.assertEqual(metric["name_zh"], name_zh)
            self.assertEqual(metric["name_en"], name_en)
        for metric in result["metrics"].values():
            if metric["name_zh"] == "過度跨步":
                self.assertNotIn(metric["name_zh"], result["form_score"]["components"])
                continue
            component = result["form_score"]["components"][metric["name_zh"]]
            self.assertEqual(
                metric["status"],
                {"low": "normal", "moderate": "warning", "high": "critical"}[
                    component["assessment"]
                ],
            )
            self.assertEqual(metric["assessment"], component["assessment"])
            self.assertEqual(metric["algorithm_version"], ALGORITHM_VERSION)
            self.assertNotIn("risk_level", metric)
            self.assertNotIn("score", metric)

    def test_direction_ambiguity_makes_signed_metrics_unavailable(self):
        direction = {
            **self.direction,
            "direction": None,
            "uncertain": True,
            "reason": "pose-facing and foot-motion directions disagree",
        }
        common = self._common_patches()
        with (
            common[0],
            common[1],
            patch(
                "side_running_metrics.resolve_verified_running_direction",
                return_value=direction,
            ),
            common[3],
            common[4],
            common[5],
            patch(
                "side_running_metrics.compute_trunk_forward_lean"
            ) as trunk,
            patch("side_running_metrics.compute_overstride") as overstride,
        ):
            metrics = analyze_side_landmarks(self.payload)["metrics"]

        self.assertEqual(
            metrics["軀幹前傾角度"]["status"],
            "insufficient_data",
        )
        self.assertIsNone(metrics["軀幹前傾角度"]["value"])
        self.assertEqual(metrics["過度跨步"]["status"], "insufficient_data")
        self.assertIsNone(metrics["過度跨步"]["value"])
        trunk.assert_not_called()
        overstride.assert_not_called()

    def test_overstride_does_not_use_all_frames_without_strike_cluster(self):
        common = self._common_patches()
        with (
            common[0],
            common[1],
            common[2],
            common[3],
            common[4],
            common[5],
            patch(
                "side_running_metrics.compute_trunk_forward_lean",
                return_value=_metric_result("forward_trunk_lean_deg", 8.4),
            ),
            patch(
                "side_running_metrics.detect_foot_strike_frames",
                return_value=[],
            ),
            patch(
                "side_running_metrics.quality_for_frames",
                return_value={"confidence": 0.72},
            ),
            patch("side_running_metrics.compute_overstride") as overstride,
        ):
            metric = analyze_side_landmarks(self.payload)["metrics"]["過度跨步"]

        self.assertEqual(metric["status"], "insufficient_data")
        self.assertIsNone(metric["value"])
        self.assertIn("all-frame fallback is disabled", metric["warnings"][0])
        overstride.assert_not_called()

    def test_mediapipe_adapter_preserves_all_snapshot_landmark_ids(self):
        point = type(
            "Point",
            (),
            {
                "x": 0.5,
                "y": 0.5,
                "z": -0.1,
                "visibility": 1.0,
                "presence": 1.0,
            },
        )()
        frame = build_side_landmark_frame(
            [point for _ in range(33)],
            frame_index=12,
            timestamp_ms=400,
        )

        self.assertEqual(len(frame["landmarks"]), 33)
        self.assertEqual(
            [item["id"] for item in frame["landmarks"]],
            list(range(33)),
        )
        self.assertEqual(frame["landmarks"][0]["name"], "nose")
        self.assertEqual(frame["landmarks"][32]["name"], "right_foot_index")


if __name__ == "__main__":
    unittest.main()
