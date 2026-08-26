import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from improvement_videos import create_improvement_video_router


@pytest.mark.parametrize(
    ("clip_id", "relative_path"),
    [
        ("knee-flexion-split-squat", "knee_flexion/split_squat.gif"),
        ("knee-flexion-box-squat", "knee_flexion/box_squat.gif"),
        ("trunk-lean-romanian-deadlift", "trunk_lean/romanian_deadlift.gif"),
        ("trunk-lean-glute-bridge", "trunk_lean/glute_bridge.gif"),
        (
            "cadence-overstride-rhythmic-run",
            "cadence_overstride/rhythmic_alternating_run.gif",
        ),
        (
            "vertical-oscillation-bent-knee-calf-raise",
            "vertical_oscillation/bent_knee_calf_raise.gif",
        ),
        (
            "vertical-oscillation-glute-bridge",
            "vertical_oscillation/glute_bridge.gif",
        ),
        ("pelvic-tilt-lateral-step-down", "pelvic_tilt/lateral_step_down.gif"),
        (
            "pelvic-tilt-banded-lateral-walk",
            "pelvic_tilt/banded_lateral_walk.gif",
        ),
        ("trunk-rotation-pallof-press", "trunk_rotation/pallof_press.gif"),
        ("trunk-rotation-side-plank", "trunk_rotation/side_plank.gif"),
    ],
)
def test_every_catalog_id_serves_its_expected_clip(tmp_path, clip_id, relative_path):
    clip_path = tmp_path / relative_path
    clip_path.parent.mkdir(parents=True, exist_ok=True)
    clip_path.write_bytes(b"GIF89a-catalog-entry")
    app = FastAPI()
    app.include_router(create_improvement_video_router(tmp_path))

    response = TestClient(app).get(f"/api/improvement-videos/{clip_id}")

    assert response.status_code == 200


def test_known_clip_id_serves_the_gif_from_the_configured_directory(tmp_path):
    clip_path = tmp_path / "knee_flexion" / "split_squat.gif"
    clip_path.parent.mkdir(parents=True)
    clip_path.write_bytes(b"GIF89a-test-content")
    app = FastAPI()
    app.include_router(create_improvement_video_router(tmp_path))

    response = TestClient(app).get(
        "/api/improvement-videos/knee-flexion-split-squat"
    )

    assert response.status_code == 200
    assert response.headers["content-type"] == "image/gif"
    assert response.content == b"GIF89a-test-content"


def test_unknown_clip_id_returns_a_typed_not_found_response(tmp_path):
    app = FastAPI()
    app.include_router(create_improvement_video_router(tmp_path))

    response = TestClient(app).get("/api/improvement-videos/not-in-the-catalog")

    assert response.status_code == 404
    assert response.json() == {
        "detail": {"code": "improvement_video_not_found", "params": {}}
    }


def test_known_clip_with_missing_file_returns_typed_unavailable_response(tmp_path):
    app = FastAPI()
    app.include_router(create_improvement_video_router(tmp_path))

    response = TestClient(app).get(
        "/api/improvement-videos/knee-flexion-split-squat"
    )

    assert response.status_code == 503
    assert response.json() == {
        "detail": {"code": "improvement_video_unavailable", "params": {}}
    }


def test_matching_etag_reuses_the_public_clip_without_sending_it_again(tmp_path):
    clip_path = tmp_path / "knee_flexion" / "split_squat.gif"
    clip_path.parent.mkdir(parents=True)
    clip_path.write_bytes(b"GIF89a-cacheable-content")
    app = FastAPI()
    app.include_router(create_improvement_video_router(tmp_path))
    client = TestClient(app)

    first_response = client.get(
        "/api/improvement-videos/knee-flexion-split-squat"
    )
    second_response = client.get(
        "/api/improvement-videos/knee-flexion-split-squat",
        headers={"If-None-Match": first_response.headers["etag"]},
    )

    assert first_response.headers["cache-control"] == "public, max-age=86400"
    assert second_response.status_code == 304
    assert second_response.content == b""
    assert second_response.headers["etag"] == first_response.headers["etag"]


def test_main_application_publishes_the_improvement_video_route():
    import main

    assert "/api/improvement-videos/{clip_id}" in main.app.openapi()["paths"]
