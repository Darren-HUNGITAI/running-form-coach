import os
from pathlib import Path

import pytest

from pose_video_gate import (
    PoseModelUnavailableError,
    analyze_video,
    get_model_asset_path,
    get_pose_model_path,
)


REAL_REAR_VIDEO_DIR = Path(
    os.getenv(
        "REAR_VIDEO_FIXTURES",
        Path(__file__).resolve().parent / "fixtures" / "videos" / "rear",
    )
)


def test_rear_pose_model_is_optional_and_fails_safely_when_absent() -> None:
    configured_path = get_pose_model_path("rear")
    if configured_path.is_file():
        assert Path(get_model_asset_path("rear")).is_file()
    else:
        with pytest.raises(PoseModelUnavailableError, match="model is unavailable"):
            get_model_asset_path("rear")


@pytest.mark.parametrize("video_name", ["rear08.mp4", "rear09.mp4"])
def test_rear_video_produces_reportable_pelvic_tilt(video_name: str) -> None:
    video_path = REAL_REAR_VIDEO_DIR / video_name
    if not video_path.is_file():
        pytest.skip(f"Real-video regression fixture is unavailable: {video_path}")

    metrics = analyze_video(video_path, "rear")
    pelvic_tilt = next(
        metric
        for metric in metrics.values()
        if isinstance(metric, dict) and metric.get("metric_id") == "pelvic_tilt"
    )

    assert pelvic_tilt["algorithm_version"] == "public-demo-v1"
    assert pelvic_tilt["status"] != "insufficient_data"
    assert pelvic_tilt["value"] is not None
    assert pelvic_tilt["diagnostics"]["sample_count"] >= 7
    assert pelvic_tilt["diagnostics"]["stance_side_sample_counts"]["left"] >= 3
    assert pelvic_tilt["diagnostics"]["stance_side_sample_counts"]["right"] >= 3
