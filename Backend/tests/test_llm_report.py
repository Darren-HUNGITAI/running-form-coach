import json
import unittest
from unittest.mock import patch

from services.llm_report import generate_posture_report


def _rear_metrics() -> dict:
    return {
        "骨盆傾斜": {"status": "warning", "value": 3.6, "unit": "degree"},
        "軀幹旋轉": {
            "status": "critical",
            "value": 0.16,
            "unit": "normalized_score",
        },
        "form_score": {
            "status": "ok",
            "value": 55.0,
            "score_coverage": 100,
            "components": {
                "骨盆傾斜": {
                    "assessment": "moderate",
                    "reference_text_zh": "參考左右骨盆下降差≤3°；超過7.5°的跨步比例達70%也須留意。",
                    "reference_text_en": "Reference: pelvic-drop difference ≤3° and persistence below 70%.",
                },
                "軀幹旋轉": {
                    "assessment": "high",
                    "reference_text_zh": "參考<8%；8–<15%為留意；≥15%為特別留意。",
                    "reference_text_en": "Reference: <8%; 8–<15% is note; ≥15% needs closer attention.",
                },
            },
        },
    }


class BilingualReportContractTests(unittest.TestCase):
    def test_one_invalid_field_keeps_other_llm_advice_and_marks_report_mixed(self):
        payload = {
            "advice_zh": {
                "骨盆傾斜": "先以舒適範圍練習單腳穩定。",
                "軀幹旋轉": "保持軀幹與骨盆自然協調。",
            },
            "summary_zh": "優先穩定骨盆控制。",
            "advice_en": {
                "骨盆傾斜": "Practise comfortable single-leg stability first.",
                "軀幹旋轉": "This predicts an injury.",
            },
            "summary_en": "Prioritize pelvic control.",
        }

        with patch(
            "services.llm_report._post_chat_completion",
            return_value=json.dumps(payload, ensure_ascii=False),
        ):
            report = generate_posture_report(_rear_metrics())

        self.assertEqual(report["report_source"], "mixed")
        self.assertEqual(report["report_fallback_reason"], "invalid_advice")
        self.assertIn("骨盆傾斜：3.6°｜先以舒適範圍練習單腳穩定。", report["report_zh"])
        self.assertIn(
            "Pelvic Tilt: 3.6° | Practise comfortable single-leg stability first.",
            report["report_en"],
        )
        self.assertIn("Trunk Rotation: 16% | Keep the trunk and pelvis coordinated", report["report_en"])
        self.assertNotIn("injury", report["report_en"].lower())

    def test_unavailable_llm_uses_per_metric_system_advice_without_changing_values(self):
        metrics = _rear_metrics()
        metrics["骨盆傾斜"] = {
            "status": "insufficient_data",
            "value": None,
            "unit": "degree",
        }

        with patch(
            "services.llm_report._post_chat_completion",
            side_effect=RuntimeError("offline"),
        ):
            report = generate_posture_report(metrics)

        self.assertEqual(report["report_source"], "fallback")
        self.assertEqual(report["report_fallback_reason"], "llm_unavailable")
        self.assertIn("骨盆傾斜：資料不足", report["report_zh"])
        self.assertIn("軀幹旋轉：16%", report["report_zh"])
        self.assertNotIn("16°", report["report_zh"])
        self.assertNotIn("0°", report["report_zh"])

    def test_rear_prompt_includes_backend_owned_reference_ranges(self):
        with patch(
            "services.llm_report._post_chat_completion",
            return_value="not json",
        ) as post:
            generate_posture_report(_rear_metrics())

        prompt = post.call_args.args[0][1]["content"]
        self.assertIn("pelvic-drop difference", prompt)
        self.assertIn("Reference: <8%; 8–<15%", prompt)
        self.assertIn('"assessment":"high"', prompt)

    def test_rejects_pain_terms_and_wrong_language_per_field(self):
        payload = {
            "advice_zh": {
                "骨盆傾斜": "忍痛繼續跑步。",
                "軀幹旋轉": "保持軀幹與骨盆自然協調。",
            },
            "summary_zh": "優先維持舒適的骨盆控制。",
            "advice_en": {
                "骨盆傾斜": "Run through the pain.",
                "軀幹旋轉": "保持自然協調。",
            },
            "summary_en": "Prioritize comfortable pelvic control.",
        }

        with patch(
            "services.llm_report._post_chat_completion",
            return_value=json.dumps(payload, ensure_ascii=False),
        ):
            report = generate_posture_report(_rear_metrics())

        self.assertEqual(report["report_source"], "mixed")
        self.assertEqual(report["report_fallback_reason"], "invalid_advice")
        self.assertNotIn("忍痛", report["report_zh"])
        self.assertNotIn("pain", report["report_en"].lower())
        self.assertNotIn("保持自然協調", report["report_en"])
        self.assertIn("保持軀幹與骨盆自然協調", report["report_zh"])
        self.assertIn("Practise comfortable single-leg stability", report["report_en"])

    def test_rejects_performance_and_nontraditional_or_mixed_chinese_fields(self):
        payload = {
            "advice_zh": {
                "骨盆傾斜": "保持自然节奏。",
                "軀幹旋轉": "Keep your stride 自然.",
            },
            "summary_zh": "感觉轻松。",
            "advice_en": {
                "骨盆傾斜": "Run faster to improve speed.",
                "軀幹旋轉": "Keep the trunk and pelvis naturally coordinated.",
            },
            "summary_en": "Prioritize a comfortable rhythm.",
        }

        with patch(
            "services.llm_report._post_chat_completion",
            return_value=json.dumps(payload, ensure_ascii=False),
        ):
            report = generate_posture_report(_rear_metrics())

        self.assertEqual(report["report_source"], "mixed")
        self.assertEqual(report["report_fallback_reason"], "invalid_advice")
        self.assertNotIn("自然节奏", report["report_zh"])
        self.assertNotIn("感觉轻松", report["report_zh"])
        self.assertNotIn("Keep your stride", report["report_zh"])
        self.assertNotIn("faster", report["report_en"].lower())
        self.assertNotIn("speed", report["report_en"].lower())
        self.assertIn("Keep the trunk and pelvis naturally coordinated", report["report_en"])

    def test_rejects_compound_symptom_terms_without_rejecting_stability(self):
        payload = {
            "advice_zh": {
                "骨盆傾斜": "先以舒適範圍練習單腳穩定。",
                "軀幹旋轉": "保持軀幹與骨盆自然協調。",
            },
            "summary_zh": "優先維持舒適的骨盆控制。",
            "advice_en": {
                "骨盆傾斜": "Avoid a headache after running.",
                "軀幹旋轉": "Practise single-leg stability at a comfortable pace.",
            },
            "summary_en": "Prioritize comfortable pelvic control.",
        }

        with patch(
            "services.llm_report._post_chat_completion",
            return_value=json.dumps(payload, ensure_ascii=False),
        ):
            report = generate_posture_report(_rear_metrics())

        self.assertEqual(report["report_source"], "mixed")
        self.assertEqual(report["report_fallback_reason"], "invalid_advice")
        self.assertNotIn("headache", report["report_en"].lower())
        self.assertIn("Practise single-leg stability", report["report_en"])

    def test_rejects_japanese_kana_in_traditional_chinese_fields(self):
        payload = {
            "advice_zh": {
                "骨盆傾斜": "自然に走る。",
                "軀幹旋轉": "保持軀幹與骨盆自然協調。",
            },
            "summary_zh": "優先維持舒適的骨盆控制。",
            "advice_en": {
                "骨盆傾斜": "Practise comfortable single-leg stability first.",
                "軀幹旋轉": "Keep the trunk and pelvis naturally coordinated.",
            },
            "summary_en": "Prioritize comfortable pelvic control.",
        }

        with patch(
            "services.llm_report._post_chat_completion",
            return_value=json.dumps(payload, ensure_ascii=False),
        ):
            report = generate_posture_report(_rear_metrics())

        self.assertEqual(report["report_source"], "mixed")
        self.assertEqual(report["report_fallback_reason"], "invalid_advice")
        self.assertNotIn("自然に走る", report["report_zh"])
        self.assertIn("保持軀幹與骨盆自然協調", report["report_zh"])

    def test_rejects_full_width_latin_in_traditional_chinese_fields(self):
        payload = {
            "advice_zh": {
                "骨盆傾斜": "Ｋｅｅｐ 自然。",
                "軀幹旋轉": "保持軀幹與骨盆自然協調。",
            },
            "summary_zh": "優先維持舒適的骨盆控制。",
            "advice_en": {
                "骨盆傾斜": "Practise comfortable single-leg stability first.",
                "軀幹旋轉": "Keep the trunk and pelvis naturally coordinated.",
            },
            "summary_en": "Prioritize comfortable pelvic control.",
        }

        with patch(
            "services.llm_report._post_chat_completion",
            return_value=json.dumps(payload, ensure_ascii=False),
        ):
            report = generate_posture_report(_rear_metrics())

        self.assertEqual(report["report_source"], "mixed")
        self.assertEqual(report["report_fallback_reason"], "invalid_advice")
        self.assertNotIn("Ｋｅｅｐ", report["report_zh"])
        self.assertIn("保持軀幹與骨盆自然協調", report["report_zh"])


if __name__ == "__main__":
    unittest.main()
