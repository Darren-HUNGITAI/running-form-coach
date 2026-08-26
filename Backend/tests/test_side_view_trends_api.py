from datetime import datetime, timezone
from types import SimpleNamespace

from main import get_side_view_trends


ACTIVE_VERSION = "public-demo-v1"


def _metric(value, *, status="ok", version=ACTIVE_VERSION):
    return {
        "status": status,
        "value": value,
        "unit": "degree",
        "algorithm_version": version,
    }


def _history(
    history_id,
    view_type,
    created_at,
    metric,
    *,
    metric_name="膝關節屈曲度",
):
    return SimpleNamespace(
        id=history_id,
        user_id="device-test",
        view_type=view_type,
        metrics_json={metric_name: metric},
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


def test_side_trend_api_averages_only_current_reportable_right_view_records():
    first = datetime(2026, 8, 1, 10, tzinfo=timezone.utc)
    second = datetime(2026, 8, 2, 10, tzinfo=timezone.utc)
    database = _FakeDatabase(
        [
            _history(1, "side_right", first, _metric(40.0, status="normal")),
            _history(2, "side_right", second, _metric(50.0, status="critical")),
            _history(3, "side_right", second, _metric(100.0, version="legacy")),
            _history(
                4,
                "side_right",
                second,
                _metric(None, status="insufficient_data"),
            ),
            _history(5, "side_left", second, _metric(5.0)),
            _history(6, "side", second, _metric(7.0)),
        ]
    )

    response = get_side_view_trends(
        user_id="device-test",
        facing="right",
        db=database,
    )

    knee = response["metrics"]["膝關節屈曲度"]
    assert response["view_type"] == "side_right"
    assert response["algorithm_version"] == ACTIVE_VERSION
    assert set(response["metrics"]) == {
        "膝關節屈曲度",
        "軀幹前傾角度",
        "步頻",
        "垂直振幅",
    }
    assert knee["average_value"] == 45.0
    assert knee["sample_count"] == 2
    assert knee["assessment"] == "low"
    assert knee["assessment_text_zh"] == "位於參考範圍"
    assert [point["history_id"] for point in knee["points"]] == [1, 2]
    assert response["metrics"]["步頻"]["status"] == "insufficient_data"
    assert response["metrics"]["步頻"]["sample_count"] == 0


def test_side_trend_api_reports_one_sample_and_backend_reference_for_empty_metrics():
    database = _FakeDatabase(
        [
            _history(
                7,
                "side_left",
                datetime(2026, 8, 3, 10, tzinfo=timezone.utc),
                _metric(165.0),
                metric_name="步頻",
            )
        ]
    )

    response = get_side_view_trends(
        user_id="device-test",
        facing="left",
        db=database,
    )

    cadence = response["metrics"]["步頻"]
    knee = response["metrics"]["膝關節屈曲度"]
    assert cadence["average_value"] == 165.0
    assert cadence["sample_count"] == 1
    assert cadence["assessment"] == "low"
    assert cadence["assessment_text_zh"] == "位於參考範圍"
    assert knee["status"] == "insufficient_data"
    assert knee["assessment_text_zh"] == "資料不足，無法判定"
    assert knee["reference_text_zh"] == (
        "示範區間（非臨床）：30–60°；20–<30°或>60–70°為留意區間；"
        "<20°或>70°為特別留意區間。"
    )
