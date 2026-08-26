"""Add short-lived analysis-video metadata to ``analysis_history``."""

from __future__ import annotations

import argparse
import json
from typing import Any

from sqlalchemy import inspect, text
from sqlalchemy.engine import Connection


MIGRATION_VERSION = "public_demo_v1_analysis_video_retention"
_TABLE_NAME = "analysis_history"
_COLUMN_DEFINITIONS = (
    (
        "analysis_video_id",
        "ALTER TABLE analysis_history "
        "ADD COLUMN analysis_video_id VARCHAR(32) NULL",
        "add analysis_video_id",
    ),
    (
        "analysis_video_expires_at",
        "ALTER TABLE analysis_history "
        "ADD COLUMN analysis_video_expires_at DATETIME NULL",
        "add analysis_video_expires_at",
    ),
)
_INDEX_DEFINITIONS = (
    (
        "ix_analysis_history_analysis_video_id",
        "CREATE UNIQUE INDEX ix_analysis_history_analysis_video_id "
        "ON analysis_history (analysis_video_id)",
        "add unique analysis_video_id index",
    ),
    (
        "ix_analysis_history_analysis_video_expires_at",
        "CREATE INDEX ix_analysis_history_analysis_video_expires_at "
        "ON analysis_history (analysis_video_expires_at)",
        "add analysis_video_expires_at index",
    ),
)


def migration_status(connection: Connection) -> dict[str, Any]:
    inspector = inspect(connection)
    if _TABLE_NAME not in inspector.get_table_names():
        raise RuntimeError("analysis_history table does not exist")
    columns = {
        column["name"] for column in inspector.get_columns(_TABLE_NAME)
    }
    indexes = {
        index["name"] for index in inspector.get_indexes(_TABLE_NAME)
    }
    return {
        "migration_version": MIGRATION_VERSION,
        "columns": {
            name: name in columns for name, _statement, _action in _COLUMN_DEFINITIONS
        },
        "indexes": {
            name: name in indexes for name, _statement, _action in _INDEX_DEFINITIONS
        },
    }


def apply_analysis_video_retention_migration(
    connection: Connection,
) -> tuple[str, ...]:
    actions: list[str] = []
    status = migration_status(connection)
    for name, statement, action in _COLUMN_DEFINITIONS:
        if not status["columns"][name]:
            connection.execute(text(statement))
            actions.append(action)

    status = migration_status(connection)
    for name, statement, action in _INDEX_DEFINITIONS:
        if not status["indexes"][name]:
            connection.execute(text(statement))
            actions.append(action)
    return tuple(actions)


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Check or apply the analysis-video retention migration."
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Apply missing nullable columns and indexes.",
    )
    args = parser.parse_args()

    from dotenv import load_dotenv

    load_dotenv()
    from database import engine

    with engine.begin() as connection:
        actions = (
            apply_analysis_video_retention_migration(connection)
            if args.apply
            else ()
        )
        status = migration_status(connection)
    print(json.dumps({"actions": actions, "status": status}, sort_keys=True))


if __name__ == "__main__":
    main()
