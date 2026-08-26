"""Shared mechanics for backend-owned history trend summaries."""

from __future__ import annotations

import math
from datetime import datetime
from typing import Any, Iterable


def finite_number(value: object) -> bool:
    return (
        isinstance(value, (int, float))
        and not isinstance(value, bool)
        and math.isfinite(float(value))
    )


def recorded_at(value: object) -> str | None:
    return value.isoformat() if isinstance(value, datetime) else None


def sorted_histories(
    histories: Iterable[Any],
    *,
    user_id: str,
    view_type: str,
) -> list[Any]:
    return sorted(
        (
            history
            for history in histories
            if getattr(history, "user_id", None) == user_id
            and getattr(history, "view_type", None) == view_type
        ),
        key=lambda history: (
            getattr(history, "created_at", datetime.min),
            getattr(history, "id", 0),
        ),
    )
