"""Persist the origin of every generated bilingual analysis report."""

from __future__ import annotations

import argparse
import json
from typing import Any

from sqlalchemy import inspect, text
from sqlalchemy.engine import Connection


MIGRATION_VERSION = "public_demo_v1_report_source_metadata"
_TABLE_NAME = "analysis_history"
_COLUMN_DEFINITIONS = (
    (
        "report_source",
        "ALTER TABLE analysis_history "
        "ADD COLUMN report_source VARCHAR(16) NOT NULL DEFAULT 'fallback'",
        "add report_source",
    ),
    (
        "report_fallback_reason",
        "ALTER TABLE analysis_history "
        "ADD COLUMN report_fallback_reason VARCHAR(80) NULL",
        "add report_fallback_reason",
    ),
)


def migration_status(connection: Connection) -> dict[str, Any]:
    inspector = inspect(connection)
    if _TABLE_NAME not in inspector.get_table_names():
        raise RuntimeError("analysis_history table does not exist")
    columns = {column["name"] for column in inspector.get_columns(_TABLE_NAME)}
    return {
        "migration_version": MIGRATION_VERSION,
        "columns": {name: name in columns for name, _statement, _action in _COLUMN_DEFINITIONS},
    }


def apply_report_source_metadata_migration(connection: Connection) -> tuple[str, ...]:
    actions: list[str] = []
    status = migration_status(connection)
    for name, statement, action in _COLUMN_DEFINITIONS:
        if not status["columns"][name]:
            connection.execute(text(statement))
            actions.append(action)
    return tuple(actions)


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Check or add report source metadata to analysis_history."
    )
    parser.add_argument("--apply", action="store_true", help="Apply missing columns.")
    args = parser.parse_args()

    from dotenv import load_dotenv

    load_dotenv()
    from database import engine

    with engine.begin() as connection:
        actions = apply_report_source_metadata_migration(connection) if args.apply else ()
        status = migration_status(connection)
    print(json.dumps({"actions": actions, "status": status}, sort_keys=True))


if __name__ == "__main__":
    main()
