"""User-visible projection for side-view metrics.

The analysis pipeline may retain calibration-only metrics, but presentation
payloads must never expose a suppressed metric or let it affect a score.
"""

from __future__ import annotations

from copy import deepcopy
from typing import Any

from side_view_metric_contract import OVERSTRIDE, SIDE_VIEW_METRIC_NAMES
from side_view_scoring import SCORE_ALGORITHM_VERSION, calculate_side_view_form_score


_SUPPRESSED_REPORT_MARKERS = (
    "過度跨步",
    "Overstride",
    "overstride",
    "縮短步幅",
    "縮短跨步",
    "落腳點更接近",
    "shorten the stride",
    "shorter stride",
    "foot lands nearer",
)


def project_side_view_metrics_for_presentation(metrics: dict[str, Any]) -> dict[str, Any]:
    """Return a display-safe copy of a side-view metrics payload.

    Existing history may contain a score calculated before Overstride became
    suppressed. Recalculate that score from the four active metrics whenever
    this is a side-view payload, so historic and new results agree.
    """
    projected = deepcopy(metrics)
    if not any(name in projected for name in SIDE_VIEW_METRIC_NAMES):
        return projected

    projected.pop(OVERSTRIDE, None)
    projected["form_score"] = calculate_side_view_form_score(projected)
    return projected


def is_legacy_side_view_metrics(metrics: dict[str, Any]) -> bool:
    """Whether a side-view payload predates the suppressed-metric score."""
    if not any(name in metrics for name in SIDE_VIEW_METRIC_NAMES):
        return False
    score = metrics.get("form_score")
    return (
        not isinstance(score, dict)
        or score.get("algorithm_version") != SCORE_ALGORITHM_VERSION
    )


def redact_suppressed_metric_report(
    report: str | None,
    *,
    remove_legacy_summary: bool = False,
) -> str:
    """Remove legacy report lines that mention the suppressed side metric."""
    if not isinstance(report, str):
        return ""
    return "\n".join(
        line
        for line in report.splitlines()
        if not any(marker in line for marker in _SUPPRESSED_REPORT_MARKERS)
        and not (
            remove_legacy_summary
            and line.lstrip().startswith(("Summary:", "總結：", "摘要："))
        )
    )
