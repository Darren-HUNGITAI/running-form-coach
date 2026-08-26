import pytest

from pose_video_gate import (
    get_rules,
    normalize_view,
    resolve_capture_view,
    resolve_manual_capture_view,
)


def test_auto_resolves_a_verified_left_facing_side_clip() -> None:
    result = resolve_capture_view(
        {
            "valid_frame_ratio": 1.0,
            "shoulder_ratio": 0.0238,
            "hip_ratio": 0.0071,
            "shoulder_z_depth_ratio": 0.9106,
            "hip_z_depth_ratio": 0.5796,
            "running_direction": {
                "direction": "right_to_left",
                "uncertain": False,
                "reason": "pose and foot motion agree",
            },
        }
    )

    assert result["status"] == "resolved"
    assert result["resolved_view"] == "side"
    assert result["facing"] == "left"
    assert result["direction"] == "Side View — Left"
    assert result["algorithm_version"] == "public-demo-v1"


def test_auto_resolves_strong_rear_geometry_without_a_facing_direction() -> None:
    result = resolve_capture_view(
        {
            "valid_frame_ratio": 0.9587,
            "shoulder_ratio": 0.4044,
            "hip_ratio": 0.2131,
            "shoulder_z_depth_ratio": 0.0749,
            "hip_z_depth_ratio": 0.0562,
            "running_direction": None,
        }
    )

    assert result["status"] == "resolved"
    assert result["resolved_view"] == "rear"
    assert result["facing"] is None
    assert result["direction"] == "Posterior View"


def test_backend_contract_accepts_auto_as_a_capture_view_mode() -> None:
    assert normalize_view("auto") == "auto"


def test_auto_requires_the_capture_view_workflow_not_a_concrete_gate() -> None:
    with pytest.raises(ValueError, match="concrete capture view"):
        get_rules("auto")


def test_manual_side_selection_has_one_canonical_direction_mapping() -> None:
    result = resolve_manual_capture_view("side", " LEFT ")

    assert result == {
        "view": "side",
        "facing": "left",
        "direction": "Side View — Left",
        "running_direction": "right_to_left",
    }


def test_auto_does_not_guess_when_pose_detection_is_unreliable() -> None:
    result = resolve_capture_view(
        {
            "valid_frame_ratio": 0.50,
            "shoulder_ratio": 0.0238,
            "hip_ratio": 0.0071,
            "shoulder_z_depth_ratio": 0.9106,
            "hip_z_depth_ratio": 0.5796,
            "running_direction": {
                "direction": "right_to_left",
                "uncertain": False,
            },
        }
    )

    assert result["status"] == "indeterminate"
    assert result["resolved_view"] is None
    assert result["direction"] is None


def test_auto_treats_missing_geometry_evidence_as_indeterminate() -> None:
    result = resolve_capture_view(
        {
            "valid_frame_ratio": 1.0,
            "shoulder_ratio": 0.02,
            "running_direction": {
                "direction": "right_to_left",
                "uncertain": False,
            },
        }
    )

    assert result["status"] == "indeterminate"
    assert result["resolved_view"] is None
    assert result["evidence"]["geometry"]["values"]["hip_ratio"] is None
