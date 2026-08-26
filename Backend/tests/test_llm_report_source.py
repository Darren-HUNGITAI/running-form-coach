import json
import unittest
from unittest.mock import patch

from services.llm_report import generate_posture_report


class ReportSourceContractTests(unittest.TestCase):
    def test_valid_structured_advice_keeps_backend_values_and_is_llm_sourced(self):
        metrics = {
            "膝關節屈曲度": {"status": "normal", "value": 41.47, "unit": "degree"},
            "軀幹前傾角度": {"status": "normal", "value": 5.51, "unit": "degree"},
            "步頻": {"status": "warning", "value": 169.83, "unit": "spm"},
            "過度跨步": {
                "status": "critical",
                "value": 0.412,
                "unit": "normalized_score",
            },
            "垂直振幅": {
                "status": "critical",
                "value": 0.354,
                "unit": "normalized_score",
            },
            "form_score": {
                "status": "ok",
                "value": 74.0,
                "score_coverage": 100,
                "components": {
                    "膝關節屈曲度": {
                        "assessment": "low",
                        "reference_text_zh": "參考35–55°；其他區間為留意。",
                        "reference_text_en": "Reference: 35–55 degrees.",
                    },
                    "軀幹前傾角度": {
                        "assessment": "low",
                        "reference_text_zh": "參考5–10°；其他區間為留意。",
                        "reference_text_en": "Reference: 5–10 degrees.",
                    },
                    "步頻": {
                        "assessment": "moderate",
                        "reference_text_zh": "參考≥170 spm；160–<170 spm為留意。",
                        "reference_text_en": "Reference: at least 170 spm.",
                    },
                    "過度跨步": {
                        "assessment": "high",
                        "reference_text_zh": "參考<10%；≥20%為特別留意。",
                        "reference_text_en": "Reference: below 10%.",
                    },
                    "垂直振幅": {
                        "assessment": "high",
                        "reference_text_zh": "參考<5%；≥10%為特別留意。",
                        "reference_text_en": "Reference: below 5%.",
                    },
                },
            },
        }
        completion = json.dumps(
            {
                "advice_zh": {
                    "膝關節屈曲度": "維持自然的支撐期彎曲。",
                    "軀幹前傾角度": "保持從腳踝帶出的輕微前傾。",
                    "步頻": "以舒適步幅逐步提高節奏。",
                    "過度跨步": "縮短步幅，讓落腳點更接近身體重心下方。",
                    "垂直振幅": "維持輕快步伐並減少不必要的上下跳動。",
                },
                "summary_zh": "優先縮短跨步並保持步伐輕快。",
                "advice_en": {
                    "膝關節屈曲度": "Keep a natural bend during support.",
                    "軀幹前傾角度": "Maintain a gentle lean from the ankles.",
                    "步頻": "Raise the rhythm gradually with a comfortable stride.",
                    "過度跨步": "Shorten the stride so the foot lands nearer the body.",
                    "垂直振幅": "Keep the steps light and reduce extra vertical movement.",
                },
                "summary_en": "Prioritize a shorter stride while keeping the steps light.",
            },
            ensure_ascii=False,
        )

        with patch(
            "services.llm_report._post_chat_completion",
            return_value=completion,
        ) as post:
            report = generate_posture_report(metrics)

        self.assertEqual(report["report_source"], "llm")
        self.assertIsNone(report["report_fallback_reason"])
        self.assertNotIn("過度跨步", report["report_zh"])
        self.assertNotIn("縮短步幅", report["report_zh"])
        self.assertNotIn("Overstride", report["report_en"])
        self.assertNotIn("shorter stride", report["report_en"])
        prompt = post.call_args.args[0][1]["content"]
        self.assertNotIn("過度跨步", prompt)
        self.assertNotIn("Reference: below 10%.", prompt)


if __name__ == "__main__":
    unittest.main()
