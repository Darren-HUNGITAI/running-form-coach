from sqlalchemy import create_engine, text

from migrations.report_source_metadata import (
    apply_report_source_metadata_migration,
    migration_status,
)


def test_report_source_migration_is_idempotent_and_adds_both_columns():
    engine = create_engine("sqlite://")
    with engine.begin() as connection:
        connection.execute(
            text(
                "CREATE TABLE analysis_history ("
                "id INTEGER PRIMARY KEY, ai_report_text_zh TEXT NOT NULL, "
                "ai_report_text_en TEXT NOT NULL)"
            )
        )

        assert apply_report_source_metadata_migration(connection) == (
            "add report_source",
            "add report_fallback_reason",
        )
        assert apply_report_source_metadata_migration(connection) == ()
        assert migration_status(connection)["columns"] == {
            "report_source": True,
            "report_fallback_reason": True,
        }
