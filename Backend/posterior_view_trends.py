"""Backend-owned all-time summaries for the two posterior-view metrics."""

from __future__ import annotations

from typing import Any, Iterable

from posterior_metric_thresholds import (
    PELVIC_SIDE_DIFFERENCE_DEG,
    PERSISTENCE_RATIO,
)
from posterior_running_metrics import (
    PELVIC_TILT_ALGORITHM_VERSION,
    TRUNK_ROTATION_ALGORITHM_VERSION,
)
from posterior_view_scoring import calculate_posterior_view_form_score
from trend_history import finite_number, recorded_at, sorted_histories


PELVIC_TILT = "骨盆傾斜"
TRUNK_ROTATION = "軀幹旋轉"
REPORTABLE_TREND_STATUSES = {"normal", "warning", "critical"}
ALGORITHM_VERSIONS = {
    PELVIC_TILT: PELVIC_TILT_ALGORITHM_VERSION,
    TRUNK_ROTATION: TRUNK_ROTATION_ALGORITHM_VERSION,
}
METRIC_UNITS = {
    PELVIC_TILT: "degree",
    TRUNK_ROTATION: "normalized_score",
}

_ADVICE_TEXTS = {
    PELVIC_TILT: {
        "low": {
            "zh": "左右支撐期的骨盆下降表現接近，建議維持穩定、放鬆的跑動節奏。",
            "en": (
                "Pelvic drop is similar between left and right stance. "
                "Maintain a stable pelvis and relaxed running rhythm."
            ),
        },
        "moderate": {
            "zh": (
                "建議比較後續多次量測是否持續出現相同趨勢，跑步時保持骨盆穩定，"
                "並維持放鬆步幅。"
            ),
            "en": (
                "Compare future measurements for the same pattern. Keep the pelvis "
                "stable and the stride relaxed while running."
            ),
        },
        "high": {
            "zh": (
                "兩項留意條件在歷史平均中同時成立，建議特別留意後續量測是否持續，"
                "並保持骨盆穩定與步幅放鬆。"
            ),
            "en": (
                "Both attention conditions are present in the historical average. "
                "Pay closer attention to whether this persists, while keeping the "
                "pelvis stable and the stride relaxed."
            ),
        },
    },
    TRUNK_ROTATION: {
        "low": {
            "zh": "兩組肩膀—骨盆對角線表現接近，建議維持肩膀放鬆與自然擺臂。",
            "en": (
                "The two shoulder–pelvis diagonal patterns are similar. "
                "Keep the shoulders relaxed and the arm swing natural."
            ),
        },
        "moderate": {
            "zh": (
                "建議留意肩膀是否放鬆、雙臂是否自然擺動，並透過後續量測觀察趨勢。"
            ),
            "en": (
                "Keep the shoulders relaxed and the arm swing natural, then use "
                "future measurements to monitor the trend."
            ),
        },
        "high": {
            "zh": (
                "平均不對稱幅度落在特別留意區間，建議特別留意肩膀放鬆與自然擺臂，"
                "並持續觀察後續量測。"
            ),
            "en": (
                "The average asymmetry is in the closer-attention range. Pay closer "
                "attention to relaxed shoulders and natural arm swing, and continue "
                "monitoring future measurements."
            ),
        },
    },
}
_INSUFFICIENT_ADVICE = {
    "zh": "請重新錄製後方視角影片，確保全身與雙腳清楚入鏡，再進行量測。",
    "en": (
        "Record another posterior-view video with the full body and both feet "
        "clearly visible, then measure again."
    ),
}


def _component_for_average(
    name: str,
    average_value: float | None,
    average_persistence: float | None = None,
) -> dict[str, Any]:
    metric: dict[str, Any] = {
        "status": "normal" if average_value is not None else "insufficient_data",
        "value": average_value,
    }
    if name == PELVIC_TILT:
        metric["diagnostics"] = {
            "persistence_above_attention": average_persistence,
        }
    return calculate_posterior_view_form_score({name: metric})["components"][name]


def _interpretation_texts(
    name: str,
    average_value: float | None,
    average_persistence: float | None,
    assessment: str | None,
) -> dict[str, str]:
    if average_value is None or assessment is None:
        return {
            "interpretation_text_zh": "資料不足，無法判定。",
            "interpretation_text_en": "Insufficient data to assess.",
        }

    if name == TRUNK_ROTATION:
        percentage = average_value * 100
        descriptions = {
            "low": ("位於參考範圍", "is within the reference range"),
            "moderate": ("稍微偏離，建議留意", "is slightly outside; worth noting"),
            "high": ("偏離較多，建議特別留意", "is further outside; pay closer attention"),
        }
        zh, en = descriptions[assessment]
        return {
            "interpretation_text_zh": f"平均為{percentage:.1f}%，{zh}。",
            "interpretation_text_en": f"The average is {percentage:.1f}% and {en}.",
        }

    assert average_persistence is not None
    angle_attention = average_value > PELVIC_SIDE_DIFFERENCE_DEG
    persistence_attention = average_persistence >= PERSISTENCE_RATIO
    percentage = average_persistence * 100
    if not angle_attention and not persistence_attention:
        return {
            "interpretation_text_zh": (
                f"平均骨盆下降為{average_value:.1f}°，位於參考範圍。"
            ),
            "interpretation_text_en": (
                f"The average pelvic drop is {average_value:.1f}° and is within "
                "the reference range."
            ),
        }
    if angle_attention and persistence_attention:
        return {
            "interpretation_text_zh": (
                f"平均骨盆下降為{average_value:.1f}°；且骨盆下降超過7.5°的跨步比例"
                f"平均達{percentage:.1f}%，建議特別留意。"
            ),
            "interpretation_text_en": (
                f"The average pelvic drop is {average_value:.1f}°. Pelvic drop also "
                f"exceeded 7.5° in an average of {percentage:.1f}% of strides; "
                "pay closer attention."
            ),
        }
    if persistence_attention:
        return {
            "interpretation_text_zh": (
                f"平均骨盆下降為{average_value:.1f}°；但骨盆下降超過7.5°的跨步比例"
                f"平均達{percentage:.1f}%，建議留意。"
            ),
            "interpretation_text_en": (
                f"The average pelvic drop is {average_value:.1f}°. However, pelvic "
                f"drop exceeded 7.5° in an average of {percentage:.1f}% of strides; "
                "worth noting."
            ),
        }
    return {
        "interpretation_text_zh": (
            f"平均骨盆下降為{average_value:.1f}°，稍微偏離，建議留意。"
        ),
        "interpretation_text_en": (
            f"The average pelvic drop is {average_value:.1f}° and is slightly "
            "outside; worth noting."
        ),
    }


def _advice_texts(name: str, assessment: str | None) -> dict[str, str]:
    source = (
        _INSUFFICIENT_ADVICE
        if assessment is None
        else _ADVICE_TEXTS[name][assessment]
    )
    return {
        "advice_text_zh": source["zh"],
        "advice_text_en": source["en"],
    }


def build_posterior_view_trend_summary(
    histories: Iterable[Any],
    *,
    user_id: str,
) -> dict[str, Any]:
    """Aggregate reportable, active-version rear records per metric."""
    rows = sorted_histories(
        histories,
        user_id=user_id,
        view_type="rear",
    )

    summaries: dict[str, dict[str, Any]] = {}
    any_points = False
    for name in (PELVIC_TILT, TRUNK_ROTATION):
        points: list[dict[str, Any]] = []
        for history in rows:
            metrics = getattr(history, "metrics_json", None)
            metric = metrics.get(name) if isinstance(metrics, dict) else None
            value = metric.get("value") if isinstance(metric, dict) else None
            if (
                not isinstance(metric, dict)
                or metric.get("status") not in REPORTABLE_TREND_STATUSES
                or metric.get("algorithm_version") != ALGORITHM_VERSIONS[name]
                or not finite_number(value)
                or float(value) < 0.0
            ):
                continue

            point = {
                "history_id": getattr(history, "id", None),
                "recorded_at": recorded_at(getattr(history, "created_at", None)),
                "value": float(value),
            }
            if name == PELVIC_TILT:
                diagnostics = metric.get("diagnostics")
                persistence = (
                    diagnostics.get("persistence_above_attention")
                    if isinstance(diagnostics, dict)
                    else None
                )
                if (
                    not finite_number(persistence)
                    or not 0.0 <= float(persistence) <= 1.0
                ):
                    continue
                point["persistence_above_attention"] = float(persistence)
            points.append(point)

        average_value = (
            sum(point["value"] for point in points) / len(points) if points else None
        )
        average_persistence = (
            sum(point["persistence_above_attention"] for point in points)
            / len(points)
            if name == PELVIC_TILT and points
            else None
        )
        component = _component_for_average(
            name,
            average_value,
            average_persistence,
        )
        assessment = component["assessment"]
        if points:
            any_points = True
        summaries[name] = {
            "status": "ok" if points else "insufficient_data",
            "average_value": average_value,
            "sample_count": len(points),
            "unit": METRIC_UNITS[name],
            "algorithm_version": ALGORITHM_VERSIONS[name],
            "assessment": assessment,
            "assessment_text_zh": component["assessment_text_zh"],
            "assessment_text_en": component["assessment_text_en"],
            "reference_text_zh": component["reference_text_zh"],
            "reference_text_en": component["reference_text_en"],
            **_interpretation_texts(
                name,
                average_value,
                average_persistence,
                assessment,
            ),
            **_advice_texts(name, assessment),
            "points": points,
        }
        if name == PELVIC_TILT:
            summaries[name]["average_persistence_above_attention"] = (
                average_persistence
            )

    return {
        "status": "ok" if any_points else "insufficient_data",
        "view_type": "rear",
        "algorithm_versions": ALGORITHM_VERSIONS,
        "metrics": summaries,
    }
