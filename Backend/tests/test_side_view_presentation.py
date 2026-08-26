from side_view_presentation import (
    project_side_view_metrics_for_presentation,
    redact_suppressed_metric_report,
)


def _metric(value: float) -> dict[str, object]:
    return {"status": "normal", "value": value}


def test_presentation_projection_hides_overstride_and_recalculates_score():
    metrics = {
        "膝關節屈曲度": _metric(45.0),
        "軀幹前傾角度": _metric(8.0),
        "步頻": _metric(165.0),
        "過度跨步": _metric(0.25),
        "垂直振幅": _metric(0.12),
        "form_score": {
            "algorithm_version": "legacy-demo",
            "value": 58.0,
        },
    }

    projected = project_side_view_metrics_for_presentation(metrics)

    assert "過度跨步" in metrics
    assert "過度跨步" not in projected
    assert "過度跨步" not in projected["form_score"]["components"]
    assert projected["form_score"]["algorithm_version"] == "public-demo-v1"
    assert projected["form_score"]["value"] == 87.5


def test_legacy_reports_remove_overstride_lines_and_advice():
    report = "\n".join(
        (
            "Knee Flexion: 45° | Keep a natural bend.",
            "Overstride: 25% | Shorten the stride so the foot lands nearer the body.",
            "Summary: Keep each landing closer to the hips.",
        )
    )

    redacted = redact_suppressed_metric_report(report, remove_legacy_summary=True)

    assert redacted == "Knee Flexion: 45° | Keep a natural bend."
