import unittest

from posterior_view_scoring import METRIC_WEIGHTS, calculate_posterior_view_form_score


def _pelvic(value, persistence, status="normal"):
    return {
        "status": status,
        "value": value,
        "diagnostics": {
            "persistence_above_attention": persistence,
        },
    }


def _trunk(value, status="normal"):
    return {"status": status, "value": value}


class PosteriorViewFormScoreTests(unittest.TestCase):
    def test_classifies_all_pelvic_attention_signal_combinations(self):
        cases = (
            (5.0, 0.499, "low", 100),
            (5.001, 0.499, "moderate", 50),
            (5.0, 0.50, "moderate", 50),
            (5.001, 0.50, "high", 0),
        )

        for value, persistence, assessment, component_score in cases:
            with self.subTest(value=value, persistence=persistence):
                result = calculate_posterior_view_form_score(
                    {
                        "骨盆傾斜": _pelvic(value, persistence),
                        "軀幹旋轉": _trunk(0.0),
                    }
                )

                component = result["components"]["骨盆傾斜"]
                self.assertEqual(
                    (component["assessment"], component["score"]),
                    (assessment, component_score),
                )

    def test_classifies_trunk_threshold_boundaries(self):
        cases = (
            (0.099, "low", 100),
            (0.10, "moderate", 50),
            (0.199, "moderate", 50),
            (0.20, "high", 0),
        )

        for value, assessment, component_score in cases:
            with self.subTest(value=value):
                result = calculate_posterior_view_form_score(
                    {
                        "骨盆傾斜": _pelvic(0.0, 0.0),
                        "軀幹旋轉": _trunk(value),
                    }
                )

                component = result["components"]["軀幹旋轉"]
                self.assertEqual(
                    (component["assessment"], component["score"]),
                    (assessment, component_score),
                )

    def test_calculates_the_equal_weight_demo_score(self):
        result = calculate_posterior_view_form_score(
            {
                "骨盆傾斜": _pelvic(5.1, 0.49),
                "軀幹旋轉": _trunk(0.20, status="critical"),
            }
        )

        self.assertEqual(
            (result["status"], result["value"], result["score_coverage"]),
            ("ok", 25.0, 100),
        )
        self.assertEqual(result["algorithm_version"], "public-demo-v1")

    def test_uses_equal_weights_for_both_demo_metrics(self):
        self.assertEqual(METRIC_WEIGHTS, {"骨盆傾斜": 0.50, "軀幹旋轉": 0.50})

    def test_produces_the_nine_equal_weight_demo_scores(self):
        pelvic_metrics = {
            100: _pelvic(5.0, 0.499),
            50: _pelvic(5.001, 0.499, status="warning"),
            0: _pelvic(5.001, 0.50, status="warning"),
        }
        trunk_metrics = {
            100: _trunk(0.099),
            50: _trunk(0.10, status="warning"),
            0: _trunk(0.20, status="critical"),
        }
        expected = {
            (100, 100): 100.0,
            (100, 50): 75.0,
            (100, 0): 50.0,
            (50, 100): 75.0,
            (50, 50): 50.0,
            (50, 0): 25.0,
            (0, 100): 50.0,
            (0, 50): 25.0,
            (0, 0): 0.0,
        }

        for component_scores, total in expected.items():
            with self.subTest(component_scores=component_scores):
                pelvic_score, trunk_score = component_scores
                result = calculate_posterior_view_form_score(
                    {
                        "骨盆傾斜": pelvic_metrics[pelvic_score],
                        "軀幹旋轉": trunk_metrics[trunk_score],
                    }
                )

                self.assertEqual(result["value"], total)

    def test_requires_both_components_without_renormalizing(self):
        cases = (
            (
                {
                    "骨盆傾斜": _pelvic(0.0, 0.0),
                    "軀幹旋轉": {
                        "status": "insufficient_data",
                        "value": None,
                    },
                },
                50,
            ),
            (
                {
                    "骨盆傾斜": {
                        "status": "insufficient_data",
                        "value": None,
                    },
                    "軀幹旋轉": _trunk(0.0),
                },
                50,
            ),
            ({}, 0),
        )

        for metrics, coverage in cases:
            with self.subTest(coverage=coverage):
                result = calculate_posterior_view_form_score(metrics)

                self.assertEqual(
                    (result["status"], result["value"], result["score_coverage"]),
                    ("insufficient_data", None, coverage),
                )

    def test_missing_pelvic_persistence_is_insufficient(self):
        result = calculate_posterior_view_form_score(
            {
                "骨盆傾斜": {
                    "status": "normal",
                    "value": 2.0,
                    "diagnostics": {},
                },
                "軀幹旋轉": _trunk(0.0),
            }
        )

        self.assertEqual(
            (result["status"], result["value"], result["score_coverage"]),
            ("insufficient_data", None, 50),
        )

    def test_components_include_plain_language_assessment_and_reference_lines(self):
        result = calculate_posterior_view_form_score(
            {
                "骨盆傾斜": _pelvic(8.1, 0.75, status="warning"),
                "軀幹旋轉": _trunk(0.117, status="warning"),
            }
        )

        pelvic = result["components"]["骨盆傾斜"]
        trunk = result["components"]["軀幹旋轉"]
        self.assertEqual(
            {
                "pelvic_assessment_zh": pelvic["assessment_text_zh"],
                "pelvic_assessment_en": pelvic["assessment_text_en"],
                "pelvic_reference_zh": pelvic["reference_text_zh"],
                "pelvic_reference_en": pelvic["reference_text_en"],
                "trunk_assessment_zh": trunk["assessment_text_zh"],
                "trunk_assessment_en": trunk["assessment_text_en"],
                "trunk_reference_zh": trunk["reference_text_zh"],
                "trunk_reference_en": trunk["reference_text_en"],
            },
            {
                "pelvic_assessment_zh": "偏離較多，建議特別留意",
                "pelvic_assessment_en": "Further outside; pay closer attention",
                "pelvic_reference_zh": (
                    "示範區間（非臨床）：左右差≤5°且標記事件比例<50%。"
                    "任一條件超出為留意區間；兩項皆超出為特別留意區間。"
                ),
                "pelvic_reference_en": (
                    "Synthetic demo range (non-clinical): left-right difference "
                    "≤5° and flagged-event ratio <50%. One exceeded condition "
                    "indicates the attention range; both indicate the closer-attention range."
                ),
                "trunk_assessment_zh": "稍微偏離，建議留意",
                "trunk_assessment_en": (
                    "Slightly outside the reference range; worth noting"
                ),
                "trunk_reference_zh": (
                    "示範區間（非臨床）：<10%；10–<20%為留意區間；≥20%為特別留意區間。"
                ),
                "trunk_reference_en": (
                    "Synthetic demo range (non-clinical): <10%; note: 10–<20%; closer attention: ≥20%."
                ),
            },
        )

    def test_insufficient_components_include_assessment_and_reference_lines(self):
        components = calculate_posterior_view_form_score({})["components"]

        self.assertEqual(
            {
                "pelvic_assessment_zh": components["骨盆傾斜"][
                    "assessment_text_zh"
                ],
                "pelvic_assessment_en": components["骨盆傾斜"][
                    "assessment_text_en"
                ],
                "pelvic_reference_zh": components["骨盆傾斜"][
                    "reference_text_zh"
                ],
                "trunk_assessment_zh": components["軀幹旋轉"][
                    "assessment_text_zh"
                ],
                "trunk_assessment_en": components["軀幹旋轉"][
                    "assessment_text_en"
                ],
                "trunk_reference_zh": components["軀幹旋轉"][
                    "reference_text_zh"
                ],
            },
            {
                "pelvic_assessment_zh": "資料不足，無法判定",
                "pelvic_assessment_en": "Insufficient data to assess",
                "pelvic_reference_zh": (
                    "示範區間（非臨床）：左右差≤5°且標記事件比例<50%。"
                    "任一條件超出為留意區間；兩項皆超出為特別留意區間。"
                ),
                "trunk_assessment_zh": "資料不足，無法判定",
                "trunk_assessment_en": "Insufficient data to assess",
                "trunk_reference_zh": (
                    "示範區間（非臨床）：<10%；10–<20%為留意區間；≥20%為特別留意區間。"
                ),
            },
        )


if __name__ == "__main__":
    unittest.main()
