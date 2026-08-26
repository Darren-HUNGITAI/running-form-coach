import pytest
from sqlalchemy import create_engine, inspect, text

from migrations.bilingual_analysis_history import (
    preflight_analysis_history_rebuild,
    rebuild_analysis_history,
)


def test_rebuild_requires_exact_preflight_confirmation_and_preserves_audit_table():
    engine = create_engine("sqlite+pysqlite:///:memory:")
    with engine.begin() as connection:
        connection.execute(
            text(
                """
                CREATE TABLE analysis_history (
                    id INTEGER PRIMARY KEY,
                    user_id VARCHAR(100) NOT NULL,
                    view_type VARCHAR(20) NOT NULL,
                    metrics_json JSON NOT NULL,
                    ai_report_text TEXT NOT NULL,
                    analysis_video_id VARCHAR(32) NULL,
                    analysis_video_expires_at DATETIME NULL,
                    created_at DATETIME NOT NULL
                )
                """
            )
        )
        connection.execute(
            text(
                """
                INSERT INTO analysis_history
                    (id, user_id, view_type, metrics_json, ai_report_text, created_at)
                VALUES
                    (1, 'test-installation', 'rear', '{}', '舊測試報告', '2026-08-01')
                """
            )
        )
        connection.execute(
            text(
                """
                CREATE TABLE capture_view_resolution_audit (
                    id INTEGER PRIMARY KEY,
                    evidence_json JSON NOT NULL
                )
                """
            )
        )
        connection.execute(
            text(
                "INSERT INTO capture_view_resolution_audit (id, evidence_json) VALUES (1, '{}')"
            )
        )

        preflight = preflight_analysis_history_rebuild(connection)
        with pytest.raises(RuntimeError, match="confirmation"):
            rebuild_analysis_history(connection, confirmation="wrong-target")

        rebuild_analysis_history(
            connection,
            confirmation=preflight["confirmation_token"],
        )

        columns = {
            column["name"]
            for column in inspect(connection).get_columns("analysis_history")
        }
        indexes = {
            index["name"]
            for index in inspect(connection).get_indexes("analysis_history")
        }
        history_count = connection.execute(
            text("SELECT COUNT(*) FROM analysis_history")
        ).scalar_one()
        audit_count = connection.execute(
            text("SELECT COUNT(*) FROM capture_view_resolution_audit")
        ).scalar_one()

    assert preflight["table"] == "analysis_history"
    assert preflight["row_count"] == 1
    assert {"ai_report_text_zh", "ai_report_text_en"} <= columns
    assert "ai_report_text" not in columns
    assert {"analysis_video_id", "analysis_video_expires_at"} <= columns
    assert {
        "ix_analysis_history_analysis_video_id",
        "ix_analysis_history_analysis_video_expires_at",
    } <= indexes
    assert history_count == 0
    assert audit_count == 1
