import unittest

from side_view_scoring import (
    METRIC_WEIGHTS,
    calculate_side_view_form_score,
    describe_side_metric,
)


def _metric(value):
    return {"status": "ok", "value": value}


def _reference_metrics():
    return {
        "膝關節屈曲度": _metric(45.0),
        "軀幹前傾角度": _metric(5.0),
        "步頻": _metric(180.0),
        "過度跨步": _metric(0.05),
        "垂直振幅": _metric(0.05),
    }


class SideViewFormScoreTests(unittest.TestCase):
    def test_calculates_the_equal_weight_demo_example(self):
        metrics = {
            "膝關節屈曲度": _metric(45.0),
            "軀幹前傾角度": _metric(5.0),
            "步頻": _metric(150.0),
            "過度跨步": _metric(0.15),
            "垂直振幅": _metric(0.25),
        }

        result = calculate_side_view_form_score(metrics)

        self.assertEqual(result["value"], 62.5)
        self.assertEqual(result["algorithm_version"], "public-demo-v1")

    def test_uses_equal_weights_for_all_four_displayed_demo_metrics(self):
        self.assertEqual(set(METRIC_WEIGHTS.values()), {0.25})
        self.assertEqual(len(METRIC_WEIGHTS), 4)

    def test_classifies_every_demo_band_boundary(self):
        cases = {
            "膝關節屈曲度": [
                (19.9, "high", 0),
                (20.0, "moderate", 50),
                (29.9, "moderate", 50),
                (30.0, "low", 100),
                (60.0, "low", 100),
                (60.1, "moderate", 50),
                (70.0, "moderate", 50),
                (70.1, "high", 0),
            ],
            "步頻": [
                (139.9, "high", 0),
                (140.0, "moderate", 50),
                (159.9, "moderate", 50),
                (160.0, "low", 100),
                (200.0, "low", 100),
                (200.1, "moderate", 50),
                (220.0, "moderate", 50),
                (220.1, "high", 0),
            ],
            "垂直振幅": [
                (0.10, "low", 100),
                (0.101, "moderate", 50),
                (0.20, "moderate", 50),
                (0.201, "high", 0),
            ],
            "軀幹前傾角度": [
                (-10.1, "high", 0),
                (-10.0, "moderate", 50),
                (-0.1, "moderate", 50),
                (0.0, "low", 100),
                (10.0, "low", 100),
                (10.1, "moderate", 50),
                (20.0, "moderate", 50),
                (20.1, "high", 0),
            ],
        }

        for metric_name, metric_cases in cases.items():
            for value, expected_assessment, expected_score in metric_cases:
                with self.subTest(metric=metric_name, value=value):
                    metrics = _reference_metrics()
                    metrics[metric_name] = _metric(value)

                    result = calculate_side_view_form_score(metrics)
                    component = result["components"][metric_name]

                    self.assertEqual(
                        (component["assessment"], component["score"]),
                        (expected_assessment, expected_score),
                    )

    def test_classifies_demo_overstride_boundaries_without_scoring_it(self):
        cases = (
            (0.10, "low"),
            (0.101, "moderate"),
            (0.20, "moderate"),
            (0.201, "high"),
        )

        for value, expected_assessment in cases:
            with self.subTest(value=value):
                result = describe_side_metric("過度跨步", value)
                self.assertEqual(result["assessment"], expected_assessment)

    def test_renormalizes_when_only_trunk_lean_is_unavailable(self):
        metrics = {
            "膝關節屈曲度": _metric(45.0),
            "軀幹前傾角度": {"status": "insufficient_data", "value": None},
            "步頻": _metric(150.0),
            "過度跨步": _metric(0.15),
            "垂直振幅": _metric(0.25),
        }

        result = calculate_side_view_form_score(metrics)

        self.assertEqual(
            (result["status"], result["value"], result["score_coverage"]),
            ("ok", 50.0, 75),
        )

    def test_rejects_score_when_fewer_than_four_metrics_are_available(self):
        metrics = _reference_metrics()
        metrics["步頻"] = {"status": "insufficient_data", "value": None}
        metrics["膝關節屈曲度"] = {"status": "insufficient_data", "value": None}

        result = calculate_side_view_form_score(metrics)

        self.assertEqual(
            (result["status"], result["value"], result["score_coverage"]),
            ("insufficient_data", None, 50),
        )

    def test_accepts_score_at_exactly_seventy_five_percent_coverage(self):
        metrics = _reference_metrics()
        metrics["軀幹前傾角度"] = {"status": "insufficient_data", "value": None}

        result = calculate_side_view_form_score(metrics)

        self.assertEqual(
            (result["status"], result["value"], result["score_coverage"]),
            ("ok", 100.0, 75),
        )

    def test_all_high_components_use_the_zero_point_demo_floor(self):
        metrics = {
            "膝關節屈曲度": _metric(80.0),
            "軀幹前傾角度": _metric(30.0),
            "步頻": _metric(120.0),
            "過度跨步": _metric(0.25),
            "垂直振幅": _metric(0.25),
        }

        result = calculate_side_view_form_score(metrics)

        self.assertEqual(result["value"], 0.0)

    def test_components_include_plain_language_assessment_and_reference_lines(self):
        metrics = _reference_metrics()
        metrics["步頻"] = _metric(150.0)

        components = calculate_side_view_form_score(metrics)["components"]

        self.assertEqual(
            components["膝關節屈曲度"]["assessment_text_zh"],
            "位於參考範圍",
        )
        self.assertEqual(
            components["步頻"]["assessment_text_zh"],
            "稍微偏離，建議留意",
        )
        self.assertNotIn("過度跨步", components)

        for component in components.values():
            self.assertTrue(component["reference_text_zh"])
            self.assertTrue(component["reference_text_en"])


if __name__ == "__main__":
    unittest.main()
