from sqlalchemy import create_engine, inspect, text

from migrations.analysis_video_retention import (
    MIGRATION_VERSION,
    apply_analysis_video_retention_migration,
    migration_status,
)


def test_migration_is_repeatable_and_preserves_existing_history():
    engine = create_engine("sqlite+pysqlite:///:memory:")
    with engine.begin() as connection:
        connection.execute(
            text(
                """
                CREATE TABLE analysis_history (
                    id INTEGER PRIMARY KEY,
                    user_id VARCHAR(100) NOT NULL,
                    view_type VARCHAR(20) NOT NULL,
                    metrics_json TEXT NOT NULL,
                    ai_report_text TEXT NOT NULL,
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
                    (1, 'legacy-installation', 'rear', '{}', 'report', '2026-08-01')
                """
            )
        )

        first_actions = apply_analysis_video_retention_migration(connection)
        second_actions = apply_analysis_video_retention_migration(connection)
        status = migration_status(connection)

        column_names = {
            column["name"] for column in inspect(connection).get_columns("analysis_history")
        }
        index_names = {
            index["name"] for index in inspect(connection).get_indexes("analysis_history")
        }
        legacy_row_count = connection.execute(
            text("SELECT COUNT(*) FROM analysis_history WHERE id = 1")
        ).scalar_one()

    assert first_actions == (
        "add analysis_video_id",
        "add analysis_video_expires_at",
        "add unique analysis_video_id index",
        "add analysis_video_expires_at index",
    )
    assert second_actions == ()
    assert MIGRATION_VERSION == "public_demo_v1_analysis_video_retention"
    assert status["migration_version"] == MIGRATION_VERSION
    assert {"analysis_video_id", "analysis_video_expires_at"} <= column_names
    assert {
        "ix_analysis_history_analysis_video_id",
        "ix_analysis_history_analysis_video_expires_at",
    } <= index_names
    assert legacy_row_count == 1
