import pytest
from fastapi import HTTPException

import main


class _BrokenDatabase:
    def query(self, *_args, **_kwargs):
        raise RuntimeError("database detail must remain internal")


@pytest.mark.parametrize(
    ("call", "expected_code"),
    [
        (lambda db: main.get_history("installation", db), "history_failed"),
        (
            lambda db: main.get_side_view_trends("installation", "left", db),
            "trends_failed",
        ),
        (
            lambda db: main.get_posterior_view_trends("installation", db),
            "trends_failed",
        ),
    ],
)
def test_read_route_failures_return_typed_errors_without_raw_details(
    call, expected_code
):
    with pytest.raises(HTTPException) as raised:
        call(_BrokenDatabase())

    assert raised.value.status_code == 500
    assert raised.value.detail == {"code": expected_code, "params": {}}
    assert "database detail" not in str(raised.value.detail)
