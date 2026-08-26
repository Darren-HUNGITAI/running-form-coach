from types import SimpleNamespace

import main


def test_history_response_exposes_persisted_report_source_and_reason():
    history = SimpleNamespace(
        id=7,
        user_id="installation-id",
        view_type="rear",
        metrics_json={},
        ai_report_text_zh="中文報告",
        ai_report_text_en="English report",
        report_source="mixed",
        report_fallback_reason="invalid_advice",
        created_at=None,
        analysis_video_id=None,
        analysis_video_expires_at=None,
    )

    response = main._history_to_dict(history)

    assert response["report_source"] == "mixed"
    assert response["report_fallback_reason"] == "invalid_advice"
