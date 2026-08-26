"""Generate bounded educational running-form reports from backend assessments."""

from __future__ import annotations

import json
import logging
import re
import unicodedata
from math import floor
from typing import Any, Literal, TypedDict

from opencc import OpenCC
from posterior_view_scoring import REFERENCE_TEXTS as POSTERIOR_REFERENCE_TEXTS
from side_view_presentation import redact_suppressed_metric_report
from side_view_scoring import REFERENCE_TEXTS as SIDE_REFERENCE_TEXTS

from .llm_chat import _post_chat_completion


logger = logging.getLogger(__name__)

REPORT_TIMEOUT_SECONDS = 8
REPORT_SOURCE_LLM = "llm"
REPORT_SOURCE_MIXED = "mixed"
REPORT_SOURCE_FALLBACK = "fallback"

SIDE_METRIC_ORDER = (
    "膝關節屈曲度",
    "軀幹前傾角度",
    "步頻",
    "垂直振幅",
)
POSTERIOR_METRIC_ORDER = ("骨盆傾斜", "軀幹旋轉")
ENGLISH_METRIC_NAMES = {
    "膝關節屈曲度": "Knee Flexion",
    "軀幹前傾角度": "Trunk Forward Lean Angle",
    "步頻": "Cadence",
    "垂直振幅": "Vertical Oscillation",
    "骨盆傾斜": "Pelvic Tilt",
    "軀幹旋轉": "Trunk Rotation",
}

_FORBIDDEN_ZH_ADVICE_TERMS = (
    "診斷",
    "醫療",
    "受傷",
    "傷害",
    "疾病",
    "治療",
    "處方",
    "復健",
    "疼痛",
    "痠痛",
    "忍痛",
    "不適",
    "風險",
    "機率",
    "概率",
    "表現",
    "成績",
    "績效",
    "速度",
    "更快",
    "體能",
    "能力",
)
_FORBIDDEN_EN_ADVICE_TERMS = (
    "diagnos",
    "injur",
    "medical",
    "disease",
    "treatment",
    "prescription",
    "rehabilitation",
    "risk",
    "probability",
    "pain",
    "hurt",
    "ache",
    "headache",
    "migraine",
    "soreness",
    "nausea",
    "dizz",
    "performance",
    "speed",
    "faster",
    "fitness",
    "athletic",
    "endurance",
)
_CJK_CHARACTER_RE = re.compile(r"[\u3400-\u9fff]")
_JAPANESE_KANA_RE = re.compile(r"[\u3040-\u30ff]")
_SIMPLIFIED_TO_TAIWAN_TRADITIONAL = OpenCC("s2twp")


class BilingualPostureReport(TypedDict):
    report_zh: str
    report_en: str
    report_source: Literal["llm", "mixed", "fallback"]
    report_fallback_reason: str | None


class _MetricContext(TypedDict):
    name_zh: str
    name_en: str
    value_zh: str
    value_en: str
    assessment: str | None
    reference_zh: str
    reference_en: str
    unavailable: bool


def _is_posterior_metrics(metrics: dict[str, Any]) -> bool:
    return any(name in metrics for name in POSTERIOR_METRIC_ORDER)


def _metric_order(metrics: dict[str, Any]) -> tuple[str, ...]:
    return POSTERIOR_METRIC_ORDER if _is_posterior_metrics(metrics) else SIDE_METRIC_ORDER


def _compact_number(value: float) -> str:
    return f"{value:.2f}".rstrip("0").rstrip(".")


def _format_percentage(value: float) -> str:
    percentage = value * 100
    truncated = floor((percentage + 1e-9) * 10) / 10
    if abs(truncated - round(truncated)) < 1e-9:
        return str(round(truncated))
    return f"{truncated:.1f}".rstrip("0").rstrip(".")


def _display_metric_value(value: object, *, english: bool) -> str:
    unavailable = "Insufficient data" if english else "資料不足"
    if not isinstance(value, dict):
        return unavailable
    if value.get("status") == "insufficient_data" or value.get("value") is None:
        return unavailable
    raw_value = value.get("value")
    if not isinstance(raw_value, (int, float)) or isinstance(raw_value, bool):
        return unavailable
    if value.get("unit") == "normalized_score":
        return f"{_format_percentage(float(raw_value))}%"
    if value.get("unit") == "degree":
        return f"{_compact_number(float(raw_value))}°"
    if value.get("unit") == "spm":
        return f"{_compact_number(float(raw_value))} spm"
    return _compact_number(float(raw_value))


def _display_form_score(metrics: dict[str, Any], *, english: bool) -> str | None:
    score = metrics.get("form_score")
    if not isinstance(score, dict):
        return None
    unavailable = "Insufficient data" if english else "資料不足"
    value = score.get("value")
    if score.get("status") != "ok" or not isinstance(value, (int, float)):
        return unavailable
    return f"{_compact_number(float(value))}/100" if english else f"{_compact_number(float(value))}分"


def _reference_texts(metrics: dict[str, Any]) -> dict[str, dict[str, str]]:
    return POSTERIOR_REFERENCE_TEXTS if _is_posterior_metrics(metrics) else SIDE_REFERENCE_TEXTS


def _metric_contexts(metrics: dict[str, Any]) -> list[_MetricContext]:
    components = metrics.get("form_score", {})
    raw_components = components.get("components", {}) if isinstance(components, dict) else {}
    references = _reference_texts(metrics)
    contexts: list[_MetricContext] = []
    for name in _metric_order(metrics):
        metric = metrics.get(name, {"status": "insufficient_data", "value": None})
        component = raw_components.get(name, {}) if isinstance(raw_components, dict) else {}
        fallback_reference = references.get(name, {})
        contexts.append(
            {
                "name_zh": name,
                "name_en": ENGLISH_METRIC_NAMES[name],
                "value_zh": _display_metric_value(metric, english=False),
                "value_en": _display_metric_value(metric, english=True),
                "assessment": component.get("assessment")
                if isinstance(component, dict)
                and component.get("assessment") in {"low", "moderate", "high"}
                else None,
                "reference_zh": component.get("reference_text_zh")
                if isinstance(component, dict)
                and isinstance(component.get("reference_text_zh"), str)
                else fallback_reference.get("zh", ""),
                "reference_en": component.get("reference_text_en")
                if isinstance(component, dict)
                and isinstance(component.get("reference_text_en"), str)
                else fallback_reference.get("en", ""),
                "unavailable": not isinstance(metric, dict)
                or metric.get("status") == "insufficient_data"
                or metric.get("value") is None,
            }
        )
    return contexts


def _report_prompt(metrics: dict[str, Any], contexts: list[_MetricContext]) -> list[dict[str, str]]:
    contract = {
        "advice_zh": {context["name_zh"]: "每項一句繁體中文教育性建議" for context in contexts},
        "summary_zh": "一項最優先且可執行的繁體中文調整",
        "advice_en": {context["name_zh"]: "One brief English educational suggestion per metric" for context in contexts},
        "summary_en": "One actionable English priority",
    }
    context_payload = {
        "view": "rear" if _is_posterior_metrics(metrics) else "side",
        "metrics": contexts,
        "form_score": _display_form_score(metrics, english=False),
        "form_score_policy": "The backend owns scores and assessments. Do not recalculate, restate, or change them.",
    }
    return [
        {
            "role": "system",
            "content": (
                "You write concise running-form education, not medical advice. "
                "Use only the backend-provided measurement, assessment, and synthetic demo range. "
                "Do not diagnose, predict injury, discuss disease, treatment, pain, risk, or performance. "
                "Use Traditional Chinese (Taiwan) only for advice_zh and summary_zh. "
                "Use English only for advice_en and summary_en. "
                "Do not include numbers, units, scores, ranges, labels, Markdown, or explanations outside JSON. "
                "Return exactly one JSON object matching this shape:\n"
                f"{json.dumps(contract, ensure_ascii=False)}"
            ),
        },
        {
            "role": "user",
            "content": json.dumps(context_payload, ensure_ascii=False, separators=(",", ":")),
        },
    ]


def _remove_thinking_text(content: str) -> str:
    cleaned = re.sub(r"<think>.*?</think>\s*", "", content, flags=re.IGNORECASE | re.DOTALL)
    cleaned = re.sub(r"<think\b[^>]*>.*$", "", cleaned, flags=re.IGNORECASE | re.DOTALL)
    cleaned = re.sub(r"<analysis>.*?</analysis>\s*", "", cleaned, flags=re.IGNORECASE | re.DOTALL)
    cleaned = re.sub(r"<analysis\b[^>]*>.*$", "", cleaned, flags=re.IGNORECASE | re.DOTALL)
    return cleaned.strip()


def _valid_advice(value: object, *, english: bool) -> str | None:
    if not isinstance(value, str):
        return None
    advice = value.strip()
    if not advice or "\n" in advice or re.search(r"\d", advice):
        return None
    normalized_advice = unicodedata.normalize("NFKC", advice)
    if english:
        if len(advice.split()) > 24:
            return None
        lower = normalized_advice.lower()
        if _CJK_CHARACTER_RE.search(normalized_advice) or not re.search(r"[a-z]", lower):
            return None
        if any(
            re.search(rf"\b{re.escape(term)}", lower)
            for term in _FORBIDDEN_EN_ADVICE_TERMS
        ):
            return None
    else:
        if len(advice) > 42:
            return None
        if (
            not _CJK_CHARACTER_RE.search(normalized_advice)
            or re.search(r"[A-Za-z]", normalized_advice)
            or _JAPANESE_KANA_RE.search(normalized_advice)
            or _SIMPLIFIED_TO_TAIWAN_TRADITIONAL.convert(normalized_advice)
            != normalized_advice
        ):
            return None
        if any(term in advice for term in _FORBIDDEN_ZH_ADVICE_TERMS):
            return None
    return advice


def _fallback_advice(context: _MetricContext, *, english: bool) -> str:
    if context["unavailable"]:
        return (
            "資料不足，請確認全身清楚入鏡後再重新量測。"
            if not english
            else "Insufficient data; record again with the full body clearly visible."
        )
    if context["assessment"] == "low":
        return (
            "目前位於合成示範範圍，維持穩定、放鬆的節奏。"
            if not english
            else "This is within the synthetic demo range; maintain a relaxed rhythm."
        )
    advice_by_metric = {
        "膝關節屈曲度": (
            "讓膝蓋在支撐期自然彎曲，避免刻意鎖膝或過度收折。",
            "Let the knee bend naturally during support without forcing it straight or deeply bent.",
        ),
        "軀幹前傾角度": (
            "從腳踝帶出自然前傾，避免只折腰或刻意後仰。",
            "Lean naturally from the ankles instead of bending only at the waist or leaning back.",
        ),
        "步頻": (
            "在舒適前提下，以小幅度逐步調整步頻。",
            "Adjust cadence gradually in small, comfortable steps.",
        ),
        "垂直振幅": (
            "維持步伐輕快，減少不必要的上下跳動。",
            "Keep the steps light and reduce unnecessary up-and-down movement.",
        ),
        "骨盆傾斜": (
            "以舒適範圍練習單腳穩定與臀部控制，避免強行矯正。",
            "Practise comfortable single-leg stability and hip control without forcing a correction.",
        ),
        "軀幹旋轉": (
            "保持軀幹與骨盆協調，避免刻意扭轉上半身。",
            "Keep the trunk and pelvis coordinated without deliberately twisting the upper body.",
        ),
    }
    return advice_by_metric[context["name_zh"]][1 if english else 0]


def _fallback_summary(contexts: list[_MetricContext], *, english: bool) -> str:
    priority = next(
        (context for context in contexts if context["assessment"] == "high"),
        next(
            (context for context in contexts if context["assessment"] == "moderate"),
            None,
        ),
    )
    if priority is None:
        return "維持穩定、放鬆的跑動節奏。" if not english else "Maintain a steady, relaxed running rhythm."
    return (
        f"優先從{priority['name_zh']}做小幅度、舒適的調整。"
        if not english
        else f"Prioritize a small, comfortable adjustment to {priority['name_en'].lower()}."
    )


def _advice_map(payload: dict[str, Any], key: str) -> dict[str, Any]:
    value = payload.get(key)
    return value if isinstance(value, dict) else {}


def _compose_report(
    contexts: list[_MetricContext],
    *,
    metrics: dict[str, Any],
    advice: dict[str, str],
    summary: str,
    english: bool,
) -> str:
    lines = []
    for context in contexts:
        label = context["name_en"] if english else context["name_zh"]
        separator = ":" if english else "："
        value = context["value_en"] if english else context["value_zh"]
        lines.append(f"{label}{separator} {value} | {advice[context['name_zh']]}" if english else f"{label}{separator}{value}｜{advice[context['name_zh']]}")
    score = _display_form_score(metrics, english=english)
    if score is not None:
        lines.append(
            f"Running Form Score: {score} | Synthetic non-clinical demo score."
            if english
            else f"跑姿總分：{score}｜非臨床合成示範分數。"
        )
    lines.append(f"Summary: {summary}" if english else f"總結：{summary}")
    return "\n".join(lines)


def generate_posture_report(metrics: dict[str, Any]) -> BilingualPostureReport:
    """Create backend-formatted reports and retain only validated LLM advice."""
    if not isinstance(metrics, dict):
        raise ValueError("metrics 必須是 JSON 物件。")

    contexts = _metric_contexts(metrics)
    payload: dict[str, Any] = {}
    base_reason: str | None = None
    try:
        completion = _post_chat_completion(
            _report_prompt(metrics, contexts),
            timeout_seconds=REPORT_TIMEOUT_SECONDS,
        )
        parsed = json.loads(_remove_thinking_text(completion))
        if not isinstance(parsed, dict):
            raise ValueError("Report completion must be a JSON object.")
        payload = parsed
    except RuntimeError:
        base_reason = "llm_unavailable"
    except (ValueError, TypeError, json.JSONDecodeError):
        base_reason = "invalid_json"

    valid_fields = 0
    total_fields = len(contexts) * 2 + 2
    invalid_advice = False
    reports: dict[str, str] = {}
    for language, advice_key, summary_key in (
        ("zh", "advice_zh", "summary_zh"),
        ("en", "advice_en", "summary_en"),
    ):
        english = language == "en"
        response_advice = _advice_map(payload, advice_key)
        selected_advice: dict[str, str] = {}
        for context in contexts:
            candidate = _valid_advice(response_advice.get(context["name_zh"]), english=english)
            if candidate is None:
                selected_advice[context["name_zh"]] = _fallback_advice(context, english=english)
                invalid_advice = True
            else:
                selected_advice[context["name_zh"]] = candidate
                valid_fields += 1
        summary = _valid_advice(payload.get(summary_key), english=english)
        if summary is None:
            summary = _fallback_summary(contexts, english=english)
            invalid_advice = True
        else:
            valid_fields += 1
        reports[language] = _compose_report(
            contexts,
            metrics=metrics,
            advice=selected_advice,
            summary=summary,
            english=english,
        )

    if valid_fields == total_fields:
        source: Literal["llm", "mixed", "fallback"] = REPORT_SOURCE_LLM
        reason = None
    elif valid_fields == 0:
        source = REPORT_SOURCE_FALLBACK
        reason = base_reason or "invalid_advice"
    else:
        source = REPORT_SOURCE_MIXED
        reason = base_reason or ("invalid_advice" if invalid_advice else None)

    if source != REPORT_SOURCE_LLM:
        logger.info("posture_report_source=%s fallback_reason=%s", source, reason)
    return {
        "report_zh": redact_suppressed_metric_report(reports["zh"]),
        "report_en": redact_suppressed_metric_report(reports["en"]),
        "report_source": source,
        "report_fallback_reason": reason,
    }
