"""Synthetic public-demo scoring for posterior-view running metrics.

The equal weights and round-number bands are illustrative only.  They are not
clinically validated and must not be presented as medical or training advice.
"""

from __future__ import annotations

import math
from typing import Any

from posterior_metric_thresholds import (
    PELVIC_SIDE_DIFFERENCE_DEG,
    PERSISTENCE_RATIO,
    TRUNK_CRITICAL,
    TRUNK_WARNING,
)


SCORE_ALGORITHM_VERSION = "public-demo-v1"
METRIC_WEIGHTS = {
    "骨盆傾斜": 0.50,
    "軀幹旋轉": 0.50,
}
SCORES_BY_ASSESSMENT = {"low": 100, "moderate": 50, "high": 0}
REPORTABLE_STATUSES = {"ok", "normal", "warning", "critical"}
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
    "骨盆傾斜": {
        "zh": (
            "示範區間（非臨床）：左右差≤5°且標記事件比例<50%。"
            "任一條件超出為留意區間；兩項皆超出為特別留意區間。"
        ),
        "en": (
            "Synthetic demo range (non-clinical): left-right difference ≤5° and "
            "flagged-event ratio <50%. One exceeded condition indicates the "
            "attention range; both indicate the closer-attention range."
        ),
    },
    "軀幹旋轉": {
        "zh": "示範區間（非臨床）：<10%；10–<20%為留意區間；≥20%為特別留意區間。",
        "en": "Synthetic demo range (non-clinical): <10%; note: 10–<20%; closer attention: ≥20%.",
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


def _finite_number(value: object) -> bool:
    return (
        isinstance(value, (int, float))
        and not isinstance(value, bool)
        and math.isfinite(float(value))
    )


def _pelvic_assessment(metric: dict[str, Any]) -> str | None:
    value = metric.get("value")
    diagnostics = metric.get("diagnostics")
    persistence = (
        diagnostics.get("persistence_above_attention")
        if isinstance(diagnostics, dict)
        else None
    )
    if (
        metric.get("status") not in REPORTABLE_STATUSES
        or not _finite_number(value)
        or not _finite_number(persistence)
        or float(value) < 0.0
        or not 0.0 <= float(persistence) <= 1.0
    ):
        return None

    side_difference_attention = float(value) > PELVIC_SIDE_DIFFERENCE_DEG
    persistent_attention = float(persistence) >= PERSISTENCE_RATIO
    if side_difference_attention and persistent_attention:
        return "high"
    if side_difference_attention or persistent_attention:
        return "moderate"
    return "low"


def _trunk_assessment(metric: dict[str, Any]) -> str | None:
    value = metric.get("value")
    if (
        metric.get("status") not in REPORTABLE_STATUSES
        or not _finite_number(value)
        or float(value) < 0.0
    ):
        return None
    if float(value) < TRUNK_WARNING:
        return "low"
    if float(value) < TRUNK_CRITICAL:
        return "moderate"
    return "high"


def calculate_posterior_view_form_score(
    metrics: dict[str, dict[str, Any]],
) -> dict[str, Any]:
    """Calculate an equal-weight all-or-nothing score for the public demo."""
    components: dict[str, dict[str, Any]] = {}
    score_coverage = 0
    weighted_sum = 0.0

    for name, weight in METRIC_WEIGHTS.items():
        metric = metrics.get(name)
        assessment = None
        if isinstance(metric, dict):
            assessment = (
                _pelvic_assessment(metric)
                if name == "骨盆傾斜"
                else _trunk_assessment(metric)
            )

        if assessment is None:
            components[name] = {
                "status": "insufficient_data",
                "assessment": None,
                "score": None,
                "weight": weight,
                **_component_display_text(name, None),
            }
            continue

        component_score = SCORES_BY_ASSESSMENT[assessment]
        components[name] = {
            "status": "ok",
            "assessment": assessment,
            "score": component_score,
            "weight": weight,
            **_component_display_text(name, assessment),
        }
        score_coverage += round(weight * 100)
        weighted_sum += component_score * weight

    is_complete = score_coverage == 100
    return {
        "status": "ok" if is_complete else "insufficient_data",
        "value": round(weighted_sum, 1) if is_complete else None,
        "unit": "score",
        "score_coverage": score_coverage,
        "algorithm_version": SCORE_ALGORITHM_VERSION,
        "components": components,
        "warnings": []
        if is_complete
        else [
            "Both posterior-view metrics must be reportable to calculate a form score."
        ],
    }
