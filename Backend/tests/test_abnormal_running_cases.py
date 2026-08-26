import unittest

from tests.fixtures.abnormal_running_cases import (
    build_rear_pelvic_asymmetry_case,
    build_rear_trunk_rotation_case,
    build_side_excessive_trunk_lean_case,
    build_side_low_cadence_case,
    build_side_low_knee_flexion_case,
    build_side_overstride_case,
    build_side_vertical_oscillation_case,
)
from posterior_running_metrics import analyze_posterior_landmarks
from side_running_metrics import analyze_side_landmarks


def _metric_by_english_name(result, name):
    return next(
        metric
        for metric in result["metrics"].values()
        if metric.get("name_en") == name
    )


def _metric_entry_by_id(result, metric_id):
    return next(
        (name, metric)
        for name, metric in result["metrics"].items()
        if metric.get("metric_id") == metric_id
    )


class AbnormalRunningCaseTests(unittest.TestCase):
    def test_side_overstride_case_is_assessed_high_at_landmark_seam(self):
        result = analyze_side_landmarks(
            build_side_overstride_case(),
            preprocess=False,
        )

        metric = _metric_by_english_name(result, "Overstride")
        self.assertEqual(metric["status"], "critical")
        self.assertGreater(metric["value"], 0.20)
        self.assertEqual(metric["assessment"], "high")
        self.assertNotIn(metric["name_zh"], result["form_score"]["components"])

    def test_side_vertical_oscillation_case_is_assessed_high_at_landmark_seam(self):
        result = analyze_side_landmarks(
            build_side_vertical_oscillation_case(),
            preprocess=False,
        )

        metric = _metric_by_english_name(result, "Vertical Oscillation")
        component = result["form_score"]["components"][metric["name_zh"]]
        self.assertEqual(metric["status"], "critical")
        self.assertGreater(metric["value"], 0.20)
        self.assertEqual(component["assessment"], "high")
        self.assertEqual(component["score"], 0)

    def test_side_low_cadence_case_is_assessed_high_at_landmark_seam(self):
        result = analyze_side_landmarks(
            build_side_low_cadence_case(),
            preprocess=False,
        )

        metric = _metric_by_english_name(result, "Cadence")
        component = result["form_score"]["components"][metric["name_zh"]]
        self.assertEqual(metric["status"], "critical")
        self.assertLess(metric["value"], 140.0)
        self.assertEqual(component["assessment"], "high")
        self.assertEqual(component["score"], 0)

    def test_side_low_knee_flexion_case_is_assessed_high_at_landmark_seam(self):
        result = analyze_side_landmarks(
            build_side_low_knee_flexion_case(),
            preprocess=False,
        )

        metric = _metric_by_english_name(result, "Knee Flexion")
        component = result["form_score"]["components"][metric["name_zh"]]
        self.assertEqual(metric["status"], "critical")
        self.assertLess(metric["value"], 20.0)
        self.assertEqual(component["assessment"], "high")
        self.assertEqual(component["score"], 0)

    def test_side_excessive_trunk_lean_case_is_assessed_high_at_landmark_seam(self):
        result = analyze_side_landmarks(
            build_side_excessive_trunk_lean_case(),
            preprocess=False,
        )

        metric = _metric_by_english_name(result, "Trunk Forward Lean Angle")
        component = result["form_score"]["components"][metric["name_zh"]]
        self.assertEqual(metric["status"], "critical")
        self.assertGreater(metric["value"], 20.0)
        self.assertEqual(component["assessment"], "high")
        self.assertEqual(component["score"], 0)

    def test_rear_pelvic_asymmetry_case_is_assessed_high_at_landmark_seam(self):
        result = analyze_posterior_landmarks(
            build_rear_pelvic_asymmetry_case(),
            preprocess=False,
        )

        name, metric = _metric_entry_by_id(result, "pelvic_tilt")
        component = result["form_score"]["components"][name]
        self.assertEqual(metric["status"], "warning")
        self.assertGreater(metric["value"], 5.0)
        self.assertGreaterEqual(
            metric["diagnostics"]["persistence_above_attention"],
            0.50,
        )
        self.assertEqual(component["assessment"], "high")
        self.assertEqual(component["score"], 0)

    def test_rear_trunk_rotation_case_is_assessed_high_at_landmark_seam(self):
        result = analyze_posterior_landmarks(
            build_rear_trunk_rotation_case(),
            preprocess=False,
        )

        name, metric = _metric_entry_by_id(result, "trunk_rotation")
        component = result["form_score"]["components"][name]
        self.assertEqual(metric["status"], "critical")
        self.assertGreaterEqual(metric["value"], 0.20)
        self.assertEqual(component["assessment"], "high")
        self.assertEqual(component["score"], 0)


if __name__ == "__main__":
    unittest.main()
