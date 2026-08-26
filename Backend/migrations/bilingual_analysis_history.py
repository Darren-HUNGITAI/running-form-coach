"""Safely rebuild only ``analysis_history`` for the bilingual report contract."""

from __future__ import annotations

import argparse
import json
from datetime import datetime
from typing import Any

from sqlalchemy import (
    JSON,
    Column,
    DateTime,
    Index,
    Integer,
    MetaData,
    String,
    Table,
    Text,
    inspect,
    text,
)
from sqlalchemy.engine import Connection


MIGRATION_VERSION = "public_demo_v1_bilingual_analysis_history"
TABLE_NAME = "analysis_history"
AUDIT_TABLE_NAME = "capture_view_resolution_audit"


def _target_table() -> Table:
    metadata = MetaData()
    table = Table(
        TABLE_NAME,
        metadata,
        Column("id", Integer, primary_key=True, autoincrement=True),
        Column("user_id", String(100), nullable=False),
        Column("view_type", String(20), nullable=False),
        Column("metrics_json", JSON, nullable=False),
        Column("ai_report_text_zh", Text, nullable=False),
        Column("ai_report_text_en", Text, nullable=False),
        Column("analysis_video_id", String(32), nullable=True),
        Column("analysis_video_expires_at", DateTime(timezone=True), nullable=True),
        Column("created_at", DateTime(timezone=True), nullable=False),
    )
    Index("ix_analysis_history_id", table.c.id)
    Index("ix_analysis_history_user_id", table.c.user_id)
    Index(
        "ix_analysis_history_analysis_video_id",
        table.c.analysis_video_id,
        unique=True,
    )
    Index(
        "ix_analysis_history_analysis_video_expires_at",
        table.c.analysis_video_expires_at,
    )
    Index("ix_analysis_history_created_at", table.c.created_at)
    return table


def preflight_analysis_history_rebuild(connection: Connection) -> dict[str, Any]:
    """Return the read-only facts that must be confirmed before rebuilding."""
    inspector = inspect(connection)
    tables = set(inspector.get_table_names())
    if TABLE_NAME not in tables:
        raise RuntimeError(f"{TABLE_NAME} table does not exist")

    url = connection.engine.url
    row_count = int(
        connection.execute(text(f"SELECT COUNT(*) FROM {TABLE_NAME}")).scalar_one()
    )
    database = url.database or "<none>"
    host = url.host or "local"
    port = f":{url.port}" if url.port is not None else ""
    target = f"{url.get_backend_name()}://{host}{port}/{database}"
    confirmation_token = f"{target}:{TABLE_NAME}:rows={row_count}"
    audit_row_count = None
    if AUDIT_TABLE_NAME in tables:
        audit_row_count = int(
            connection.execute(
                text(f"SELECT COUNT(*) FROM {AUDIT_TABLE_NAME}")
            ).scalar_one()
        )

    return {
        "migration_version": MIGRATION_VERSION,
        "target": target,
        "database": database,
        "table": TABLE_NAME,
        "row_count": row_count,
        "columns": [
            column["name"] for column in inspector.get_columns(TABLE_NAME)
        ],
        "indexes": [
            index["name"] for index in inspector.get_indexes(TABLE_NAME)
        ],
        "audit_table_present": AUDIT_TABLE_NAME in tables,
        "audit_row_count": audit_row_count,
        "confirmation_token": confirmation_token,
    }


def rebuild_analysis_history(
    connection: Connection,
    *,
    confirmation: str,
) -> dict[str, Any]:
    """Drop and recreate only the confirmed disposable history table."""
    preflight = preflight_analysis_history_rebuild(connection)
    if confirmation != preflight["confirmation_token"]:
        raise RuntimeError(
            "Exact preflight confirmation is required before rebuilding analysis_history."
        )

    target_table = _target_table()
    target_table.drop(connection, checkfirst=False)
    target_table.create(connection, checkfirst=False)
    return preflight_analysis_history_rebuild(connection)


def main() -> None:
    parser = argparse.ArgumentParser(
        description=(
            "Read-only preflight, or rebuild only analysis_history for bilingual reports."
        )
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Apply the destructive table rebuild after explicit target confirmation.",
    )
    parser.add_argument(
        "--confirm-target",
        default="",
        help="Exact confirmation_token printed by a separate read-only preflight run.",
    )
    args = parser.parse_args()

    from dotenv import load_dotenv

    load_dotenv()
    from database import engine

    with engine.begin() as connection:
        before = preflight_analysis_history_rebuild(connection)
        after = None
        if args.apply:
            after = rebuild_analysis_history(
                connection,
                confirmation=args.confirm_target,
            )
    print(
        json.dumps(
            {"preflight": before, "after": after},
            ensure_ascii=False,
            sort_keys=True,
            default=lambda value: (
                value.isoformat() if isinstance(value, datetime) else str(value)
            ),
        )
    )


if __name__ == "__main__":
    main()
