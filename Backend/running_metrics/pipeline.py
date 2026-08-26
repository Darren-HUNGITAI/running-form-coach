"""Top-level running metrics analysis pipeline."""

from __future__ import annotations

from typing import Any

from running_metrics.config import MVP_WARNING
from running_metrics.landmark_schema import load_landmark_json, validate_landmark_payload
from running_metrics.mediapipe_runner import extract_pose_landmarks
from running_metrics.metrics.cadence import compute_cadence
from running_metrics.metrics.knee_flexion import compute_knee_flexion
from running_metrics.metrics.overstride import compute_overstride
from running_metrics.metrics.pelvic_tilt import compute_pelvic_tilt
from running_metrics.metrics.tibial_inclination import compute_tibial_inclination
from running_metrics.metrics.trunk_rotation import compute_trunk_rotation
from running_metrics.metrics.trunk_forward_lean import compute_trunk_forward_lean
from running_metrics.metrics.vertical_oscillation import compute_vertical_oscillation
from running_metrics.preprocessing import clean_landmark_payload


def _overall_status(metrics: dict[str, dict[str, Any]]) -> str:
    if not metrics:
        return "invalid_view"
    if all(metric["status"] == "insufficient_data" for metric in metrics.values()):
        return "insufficient_data"
    return "ok"


def _overall_risk(metrics: dict[str, dict[str, Any]]) -> str | None:
    order = {"low": 0, "moderate": 1, "high": 2}
    risks = [metric.get("risk_level") for metric in metrics.values() if metric.get("risk_level") in order]
    if not risks:
        return None
    return max(risks, key=lambda risk: order[risk])


def analyze_landmark_payload(
    payload: dict[str, Any],
    view: str,
    side_leg: str | None = None,
    running_direction: str | None = None,
) -> dict[str, Any]:
    """Analyze an already-loaded or already-extracted landmark payload."""
    payload = clean_landmark_payload(payload)
    validation_errors = validate_landmark_payload(payload)
    if validation_errors:
        return {
            "video_id": payload.get("video_id"),
            "view": view,
            "fps": payload.get("fps"),
            "status": "invalid_input",
            "metrics": {},
            "summary": {"overall_risk_level": None, "main_findings": [], "warnings": validation_errors},
        }

    if view == "invalid":
        return {
            "video_id": payload.get("video_id"),
            "view": view,
            "fps": payload.get("fps"),
            "status": "invalid_view",
            "metrics": {},
            "summary": {"overall_risk_level": None, "main_findings": [], "warnings": ["Input view is invalid; no metrics were calculated."]},
        }

    metrics: dict[str, dict[str, Any]]
    if view == "side":
        metrics = {
            "overstride": compute_overstride(payload, side_leg=side_leg, running_direction=running_direction),
            "vertical_oscillation": compute_vertical_oscillation(payload),
            "knee_flexion": compute_knee_flexion(payload, side_leg=side_leg),
            "tibial_inclination": compute_tibial_inclination(payload, side_leg=side_leg, running_direction=running_direction),
            "trunk_forward_lean": compute_trunk_forward_lean(payload, running_direction=running_direction, side_leg=side_leg),
            "cadence": compute_cadence(payload, side_leg=side_leg),
        }
    elif view == "rear":
        metrics = {
            "pelvic_tilt": compute_pelvic_tilt(payload),
            "trunk_rotation": compute_trunk_rotation(payload),
        }
    else:
        metrics = {}

    return {
        "video_id": payload.get("video_id"),
        "view": view,
        "fps": payload.get("fps"),
        "status": _overall_status(metrics),
        "metrics": metrics,
        "summary": {
            "overall_risk_level": _overall_risk(metrics),
            "main_findings": [metric["message"] for metric in metrics.values() if metric.get("message")],
            "warnings": [MVP_WARNING, "2D video landmarks are proxies and do not replace calibrated 3D biomechanics."],
        },
    }


def analyze_running_metrics(
    input_path: str,
    view: str,
    side_leg: str | None = None,
    running_direction: str | None = None,
    input_type: str = "auto",
) -> dict[str, Any]:
    """Analyze a landmark JSON or video and return a structured JSON report."""
    if input_type == "auto":
        input_type = "landmark_json" if input_path.lower().endswith(".json") else "video"
    if input_type == "landmark_json":
        payload = load_landmark_json(input_path)
    elif input_type == "video":
        payload = extract_pose_landmarks(input_path)
    else:
        raise ValueError("input_type must be 'auto', 'video', or 'landmark_json'")

    return analyze_landmark_payload(payload, view=view, side_leg=side_leg, running_direction=running_direction)
