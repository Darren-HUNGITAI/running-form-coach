"""Backend-owned all-time summaries for the visible side-view metrics."""

from __future__ import annotations

from typing import Any, Iterable

from side_running_metrics import ALGORITHM_VERSION
from side_view_metric_contract import OVERSTRIDE, SIDE_VIEW_METRIC_NAMES, SIDE_VIEW_METRIC_UNITS
from side_view_scoring import REPORTABLE_METRIC_STATUSES, describe_side_metric
from trend_history import finite_number, recorded_at, sorted_histories


def build_side_view_trend_summary(
    histories: Iterable[Any],
    *,
    user_id: str,
    facing: str,
) -> dict[str, Any]:
    """Aggregate reportable, active-version records for one canonical side."""
    view_type = f"side_{facing}"
    rows = sorted_histories(
        histories,
        user_id=user_id,
        view_type=view_type,
    )

    summaries: dict[str, dict[str, Any]] = {}
    any_points = False
    for name in SIDE_VIEW_METRIC_NAMES:
        if name == OVERSTRIDE:
            continue
        points: list[dict[str, Any]] = []
        for history in rows:
            metrics = getattr(history, "metrics_json", None)
            metric = metrics.get(name) if isinstance(metrics, dict) else None
            value = metric.get("value") if isinstance(metric, dict) else None
            if (
                not isinstance(metric, dict)
                or metric.get("status") not in REPORTABLE_METRIC_STATUSES
                or metric.get("algorithm_version") != ALGORITHM_VERSION
                or not finite_number(value)
            ):
                continue
            points.append(
                {
                    "history_id": getattr(history, "id", None),
                    "recorded_at": recorded_at(getattr(history, "created_at", None)),
                    "value": float(value),
                }
            )

        if not points:
            summaries[name] = {
                "status": "insufficient_data",
                "average_value": None,
                "sample_count": 0,
                "unit": SIDE_VIEW_METRIC_UNITS[name],
                "algorithm_version": ALGORITHM_VERSION,
                **describe_side_metric(name, None),
                "points": [],
            }
            continue

        any_points = True
        average = sum(point["value"] for point in points) / len(points)
        summaries[name] = {
            "status": "ok",
            "average_value": average,
            "sample_count": len(points),
            "unit": SIDE_VIEW_METRIC_UNITS[name],
            "algorithm_version": ALGORITHM_VERSION,
            **describe_side_metric(name, average),
            "points": points,
        }

    return {
        "status": "ok" if any_points else "insufficient_data",
        "view_type": view_type,
        "algorithm_version": ALGORITHM_VERSION,
        "metrics": summaries,
    }
