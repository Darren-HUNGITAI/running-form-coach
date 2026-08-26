"""Synthetic public-demo scoring for side-view running metrics.

The round-number bands below are intentionally simple examples.  They are not
clinically validated and must not be presented as medical or training advice.
"""

from __future__ import annotations

from typing import Any

from side_view_metric_contract import (
    CADENCE,
    KNEE_FLEXION,
    OVERSTRIDE,
    TRUNK_FORWARD_LEAN,
    VERTICAL_OSCILLATION,
)


SCORE_ALGORITHM_VERSION = "public-demo-v1"
MIN_SCORE_COVERAGE = 0.75
METRIC_WEIGHTS = {
    KNEE_FLEXION: 0.25,
    TRUNK_FORWARD_LEAN: 0.25,
    CADENCE: 0.25,
    VERTICAL_OSCILLATION: 0.25,
}
SCORES_BY_ASSESSMENT = {"low": 100, "moderate": 50, "high": 0}
METRIC_STATUS_BY_ASSESSMENT = {
    "low": "normal",
    "moderate": "warning",
    "high": "critical",
}
# `ok` remains reportable so historical analyses written before the unified
# severity contract continue to contribute to trends and form-score reads.
REPORTABLE_METRIC_STATUSES = frozenset(
    {"ok", *METRIC_STATUS_BY_ASSESSMENT.values()}
)
ASSESSMENT_TEXTS = {
    "low": {"zh": "位於參考範圍", "en": "Within the reference range"},
    "moderate": {
        "zh": "稍微偏離，建議留意",
        "en": "Slightly outside the reference range; worth noting",
    },
    "high": {
        "zh": "偏離較多，建議特別留意",
        "en": "Further outside; pay closer attention",
    },
    None: {
        "zh": "資料不足，無法判定",
        "en": "Insufficient data to assess",
    },
}
REFERENCE_TEXTS = {
    KNEE_FLEXION: {
        "zh": "示範區間（非臨床）：30–60°；20–<30°或>60–70°為留意區間；<20°或>70°為特別留意區間。",
        "en": "Synthetic demo range (non-clinical): 30–60°; note: 20–<30° or >60–70°; closer attention: <20° or >70°.",
    },
    TRUNK_FORWARD_LEAN: {
        "zh": "示範區間（非臨床）：0–10°；-10–<0°或>10–20°為留意區間；<-10°或>20°為特別留意區間。",
        "en": "Synthetic demo range (non-clinical): 0–10°; note: -10–<0° or >10–20°; closer attention: <-10° or >20°.",
    },
    CADENCE: {
        "zh": "示範區間（非臨床）：160–200 spm；140–<160或>200–220 spm為留意區間；<140或>220 spm為特別留意區間。",
        "en": "Synthetic demo range (non-clinical): 160–200 spm; note: 140–<160 or >200–220 spm; closer attention: <140 or >220 spm.",
    },
    OVERSTRIDE: {
        "zh": "示範區間（非臨床）：≤10%；>10–20%為留意區間；>20%為特別留意區間。",
        "en": "Synthetic demo range (non-clinical): ≤10%; note: >10–20%; closer attention: >20%.",
    },
    VERTICAL_OSCILLATION: {
        "zh": "示範區間（非臨床）：≤10%；>10–20%為留意區間；>20%為特別留意區間。",
        "en": "Synthetic demo range (non-clinical): ≤10%; note: >10–20%; closer attention: >20%.",
    },
}


def _component_display_text(name: str, assessment: str | None) -> dict[str, str]:
    assessment_text = ASSESSMENT_TEXTS[assessment]
    reference_text = REFERENCE_TEXTS[name]
    return {
        "assessment_text_zh": assessment_text["zh"],
        "assessment_text_en": assessment_text["en"],
        "reference_text_zh": reference_text["zh"],
        "reference_text_en": reference_text["en"],
    }


def describe_side_metric(
    name: str,
    value: float | None,
) -> dict[str, str | None]:
    """Return the backend-owned interpretation for one value or missing data."""
    assessment = _component_assessment(name, value) if value is not None else None
    return {
        "assessment": assessment,
        **_component_display_text(name, assessment),
    }


def _component_assessment(name: str, value: float) -> str:
    if name == OVERSTRIDE:
        return "low" if value <= 0.10 else "moderate" if value <= 0.20 else "high"
    if name == KNEE_FLEXION:
        if 30.0 <= value <= 60.0:
            return "low"
        if 20.0 <= value <= 70.0:
            return "moderate"
        return "high"
    if name == CADENCE:
        if 160.0 <= value <= 200.0:
            return "low"
        if 140.0 <= value <= 220.0:
            return "moderate"
        return "high"
    if name == VERTICAL_OSCILLATION:
        return "low" if value <= 0.10 else "moderate" if value <= 0.20 else "high"
    if name == TRUNK_FORWARD_LEAN:
        if 0.0 <= value <= 10.0:
            return "low"
        if -10.0 <= value <= 20.0:
            return "moderate"
        return "high"
    raise KeyError(f"Unsupported side-view metric: {name}")


def _is_reportable_metric(metric: Any) -> bool:
    value = metric.get("value") if isinstance(metric, dict) else None
    return (
        isinstance(metric, dict)
        and metric.get("status") in REPORTABLE_METRIC_STATUSES
        and isinstance(value, (int, float))
        and not isinstance(value, bool)
    )


def calculate_side_view_form_score(
    metrics: dict[str, dict[str, Any]],
) -> dict[str, Any]:
    """Calculate an equal-weight synthetic score for four displayed metrics."""
    components = {}
    coverage_ratio = 0.0
    weighted_sum = 0.0
    for name, weight in METRIC_WEIGHTS.items():
        metric = metrics.get(name)
        value = metric.get("value") if isinstance(metric, dict) else None
        is_available = _is_reportable_metric(metric)
        if not is_available:
            components[name] = {
                "status": "insufficient_data",
                "assessment": None,
                "score": None,
                "weight": weight,
                **_component_display_text(name, None),
            }
            continue

        assessment = _component_assessment(name, float(value))
        score = SCORES_BY_ASSESSMENT[assessment]
        components[name] = {
            "status": "ok",
            "assessment": assessment,
            "score": score,
            "weight": weight,
            **_component_display_text(name, assessment),
        }
        coverage_ratio += weight
        weighted_sum += score * weight

    score_coverage = round(coverage_ratio * 100)
    has_enough_coverage = coverage_ratio + 1e-9 >= MIN_SCORE_COVERAGE
    return {
        "status": "ok" if has_enough_coverage else "insufficient_data",
        "value": round(weighted_sum / coverage_ratio, 1)
        if has_enough_coverage
        else None,
        "unit": "score",
        "score_coverage": score_coverage,
        "algorithm_version": SCORE_ALGORITHM_VERSION,
        "components": components,
        "warnings": []
        if has_enough_coverage
        else [
            "Not enough reportable side-view metric coverage to calculate a form score."
        ],
    }


def apply_side_metric_assessments(metrics: dict[str, dict[str, Any]]) -> dict[str, Any]:
    """Attach one backend-owned severity status to each reportable side metric.

    The form-score component remains the detailed assessment payload.  Metric
    status is its presentation and recommendation-ready projection, while an
    unavailable measurement remains ``insufficient_data``.
    """
    form_score = calculate_side_view_form_score(metrics)
    components = form_score["components"]
    for name, metric in metrics.items():
        if not isinstance(metric, dict) or not _is_reportable_metric(metric):
            continue
        component = components.get(name)
        assessment = (
            component.get("assessment")
            if isinstance(component, dict)
            else _component_assessment(name, float(metric["value"]))
        )
        metric["assessment"] = assessment
        if assessment in METRIC_STATUS_BY_ASSESSMENT:
            metric["status"] = METRIC_STATUS_BY_ASSESSMENT[assessment]
    return form_score
