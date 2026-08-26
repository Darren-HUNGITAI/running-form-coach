from datetime import datetime, timezone
from types import SimpleNamespace

import pytest

from main import get_posterior_view_trends


def _pelvic(
    value,
    persistence,
    *,
    status="normal",
    version="public-demo-v1",
):
    return {
        "status": status,
        "value": value,
        "unit": "degree",
        "algorithm_version": version,
        "diagnostics": {
            "persistence_above_attention": persistence,
        },
    }


def _trunk(value, *, status="normal", version="public-demo-v1"):
    return {
        "status": status,
        "value": value,
        "unit": "normalized_score",
        "algorithm_version": version,
    }


def _history(history_id, view_type, created_at, metrics, *, user_id="device-test"):
    return SimpleNamespace(
        id=history_id,
        user_id=user_id,
        view_type=view_type,
        metrics_json=metrics,
        created_at=created_at,
    )


class _FakeQuery:
    def __init__(self, rows):
        self._rows = rows

    def filter(self, *_conditions):
        return self

    def order_by(self, *_columns):
        return self

    def all(self):
        return self._rows


class _FakeDatabase:
    def __init__(self, rows):
        self._rows = rows

    def query(self, *_columns):
        return _FakeQuery(self._rows)


def test_posterior_trend_api_averages_current_reportable_records_per_metric():
    first = datetime(2026, 8, 1, 10, tzinfo=timezone.utc)
    second = datetime(2026, 8, 2, 10, tzinfo=timezone.utc)
    third = datetime(2026, 8, 3, 10, tzinfo=timezone.utc)
    database = _FakeDatabase(
        [
            _history(
                1,
                "rear",
                first,
                {"骨盆傾斜": _pelvic(1.0, 0.80), "軀幹旋轉": _trunk(0.06)},
            ),
            _history(
                2,
                "rear",
                second,
                {"骨盆傾斜": _pelvic(2.0, 0.70), "軀幹旋轉": _trunk(0.10)},
            ),
            _history(
                3,
                "rear",
                third,
                {"骨盆傾斜": _pelvic(4.0, 0.60), "軀幹旋轉": _trunk(0.14)},
            ),
            _history(
                4,
                "rear",
                third,
                {
                    "骨盆傾斜": _pelvic(100.0, 1.0, version="legacy"),
                    "軀幹旋轉": _trunk(1.0, version="legacy"),
                },
            ),
            _history(
                5,
                "rear",
                third,
                {
                    "骨盆傾斜": _pelvic(
                        None,
                        None,
                        status="insufficient_data",
                    ),
                    "軀幹旋轉": _trunk(None, status="insufficient_data"),
                },
            ),
            _history(
                6,
                "side_right",
                third,
                {"骨盆傾斜": _pelvic(9.0, 1.0), "軀幹旋轉": _trunk(0.9)},
            ),
        ]
    )

    response = get_posterior_view_trends(user_id="device-test", db=database)

    assert response["view_type"] == "rear"
    assert response["algorithm_versions"] == {
        "骨盆傾斜": "public-demo-v1",
        "軀幹旋轉": "public-demo-v1",
    }

    pelvic = response["metrics"]["骨盆傾斜"]
    assert pelvic["average_value"] == 7 / 3
    assert pelvic["average_persistence_above_attention"] == pytest.approx(0.70)
    assert pelvic["sample_count"] == 3
    assert pelvic["assessment"] == "moderate"
    assert pelvic["interpretation_text_zh"].endswith("建議留意。")
    assert [point["history_id"] for point in pelvic["points"]] == [1, 2, 3]

    trunk = response["metrics"]["軀幹旋轉"]
    assert trunk["average_value"] == pytest.approx(0.10)
    assert trunk["sample_count"] == 3
    assert trunk["assessment"] == "moderate"
    assert trunk["interpretation_text_zh"] == (
        "平均為10.0%，稍微偏離，建議留意。"
    )
    assert [point["history_id"] for point in trunk["points"]] == [1, 2, 3]


def test_posterior_trend_api_keeps_metric_sample_counts_independent():
    recorded_at = datetime(2026, 8, 3, 10, tzinfo=timezone.utc)
    database = _FakeDatabase(
        [
            _history(
                10,
                "rear",
                recorded_at,
                {
                    "骨盆傾斜": _pelvic(5.1, 0.70),
                    "軀幹旋轉": _trunk(None, status="insufficient_data"),
                },
            ),
            _history(
                11,
                "rear",
                recorded_at,
                {
                    "骨盆傾斜": _pelvic(1.0, None),
                    "軀幹旋轉": _trunk(0.07),
                },
            ),
        ]
    )

    response = get_posterior_view_trends(user_id="device-test", db=database)

    pelvic = response["metrics"]["骨盆傾斜"]
    trunk = response["metrics"]["軀幹旋轉"]
    assert pelvic["sample_count"] == 1
    assert pelvic["average_value"] == 5.1
    assert pelvic["assessment"] == "high"
    assert "特別留意" in pelvic["advice_text_zh"]
    assert trunk["sample_count"] == 1
    assert trunk["average_value"] == 0.07
    assert trunk["assessment"] == "low"


def test_posterior_trend_api_returns_backend_reference_when_no_metric_is_valid():
    response = get_posterior_view_trends(
        user_id="device-test",
        db=_FakeDatabase([]),
    )

    assert response["status"] == "insufficient_data"
    for metric in response["metrics"].values():
        assert metric["status"] == "insufficient_data"
        assert metric["average_value"] is None
        assert metric["sample_count"] == 0
        assert metric["assessment"] is None
        assert metric["interpretation_text_zh"] == "資料不足，無法判定。"
        assert metric["advice_text_zh"].startswith("請重新錄製後方視角影片")
        assert metric["points"] == []

    assert response["metrics"]["骨盆傾斜"]["reference_text_zh"] == (
        "示範區間（非臨床）：左右差≤5°且標記事件比例<50%。"
        "任一條件超出為留意區間；兩項皆超出為特別留意區間。"
    )
    assert response["metrics"]["軀幹旋轉"]["reference_text_zh"] == (
        "示範區間（非臨床）：<10%；10–<20%為留意區間；≥20%為特別留意區間。"
    )
