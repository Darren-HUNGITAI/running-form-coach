import unittest

from metric_warnings import localize_metric_warnings


class MetricWarningLocalizationTests(unittest.TestCase):
    def test_recursively_replaces_internal_warning_sentences_with_bilingual_objects(self):
        raw = {
            "metrics": {
                "Cadence": {
                    "warnings": [
                        "Fewer than three stance phases were available; interpret with caution.",
                        "An implementation-only diagnostic that must not reach the client.",
                    ]
                }
            },
            "form_score": {"warnings": []},
        }

        localized = localize_metric_warnings(raw)

        self.assertEqual(
            localized["metrics"]["Cadence"]["warnings"][0],
            {
                "code": "limited_samples",
                "text_zh": "可用步態週期較少，請將本次數值視為初步參考。",
                "text_en": "Few gait cycles were available, so treat this result as preliminary.",
                "params": {},
            },
        )
        unknown = localized["metrics"]["Cadence"]["warnings"][1]
        self.assertEqual(unknown["code"], "metric_quality_notice")
        self.assertNotIn("implementation-only", str(unknown).lower())
        self.assertEqual(localized["form_score"]["warnings"], [])
        self.assertIsInstance(raw["metrics"]["Cadence"]["warnings"][0], str)

    def test_preserves_an_already_localized_warning_object(self):
        warning = {
            "code": "custom_notice",
            "text_zh": "中文",
            "text_en": "English",
            "params": {"count": 2},
        }

        localized = localize_metric_warnings({"warnings": [warning]})

        self.assertEqual(localized["warnings"], [warning])


if __name__ == "__main__":
    unittest.main()
