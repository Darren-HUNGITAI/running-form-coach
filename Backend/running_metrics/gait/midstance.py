"""Midstance detection from stance intervals.

The project midstance event is the frame between initial contact and toe-off
with the maximum knee flexion angle.
"""

from __future__ import annotations

from dataclasses import replace
import math
from statistics import median
from typing import Any

from running_metrics.config import MIN_VISIBILITY
from running_metrics.gait.gait_events import create_stance_phases, detect_initial_contact_frames, detect_toe_off_frames
from running_metrics.gait.models import StancePhase
from running_metrics.geometry import angle_between_points, midpoint_2d
from running_metrics.landmark_schema import frame_landmark

GROSS_KNEE_FLEXION_TRIGGER_DEG = 80.0
AMBIGUOUS_KNEE_FLEXION_TRIGGER_DEG = 60.0
ANGLE_OUTLIER_MIN_DEG = 15.0
ANGLE_PERSISTENCE_TOLERANCE_DEG = 10.0
SEGMENT_LENGTH_DEVIATION_RATIO = 0.20
DEPTH_SEPARATION_MIN = 0.15
JOINT_LABEL_OVERLAP_DISTANCE = 0.03
JOINT_LABEL_SWITCH_PENALTY = 0.05


def knee_flexion_at_frame(payload: dict[str, Any], frame_index: int, side_leg: str) -> float | None:
    """Return knee flexion at a frame as 180 degrees minus the hip-knee-ankle angle."""
    frame = payload["frames"][frame_index]
    width = float(payload.get("width") or 1.0)
    height = float(payload.get("height") or 1.0)
    angle = angle_between_points(
        frame_landmark(frame, f"{side_leg}_hip"),
        frame_landmark(frame, f"{side_leg}_knee"),
        frame_landmark(frame, f"{side_leg}_ankle"),
        x_scale=width,
        y_scale=height,
    )
    return None if angle is None else 180.0 - angle


def _other_side(side: str) -> str:
    return "right" if side == "left" else "left"


def _valid_point(point: dict[str, Any] | None) -> bool:
    return (
        point is not None
        and "x" in point
        and "y" in point
        and float(point.get("visibility", 1.0)) >= MIN_VISIBILITY
    )


def _scaled_distance(
    first: dict[str, Any],
    second: dict[str, Any],
    width: float,
    height: float,
) -> float:
    dx = (float(second["x"]) - float(first["x"])) * width / max(height, 1.0)
    dy = float(second["y"]) - float(first["y"])
    return math.hypot(dx, dy)


def _candidate_sample(
    payload: dict[str, Any],
    frame_index: int,
    target_side: str,
    ankle_side: str,
    knee_side: str | None = None,
    hip_side: str | None = None,
) -> dict[str, Any] | None:
    knee_side = knee_side or target_side
    hip_side = hip_side or target_side
    frame = payload["frames"][frame_index]
    hip = frame_landmark(frame, f"{hip_side}_hip")
    knee = frame_landmark(frame, f"{knee_side}_knee")
    ankle = frame_landmark(frame, f"{ankle_side}_ankle")
    heel = frame_landmark(frame, f"{ankle_side}_heel")
    foot_index = frame_landmark(frame, f"{ankle_side}_foot_index")
    if not all(_valid_point(point) for point in (hip, knee, ankle)):
        return None

    width = float(payload.get("width") or 1.0)
    height = float(payload.get("height") or 1.0)
    angle = angle_between_points(hip, knee, ankle, x_scale=width, y_scale=height)
    if angle is None:
        return None
    z_values = [
        float(point["z"])
        for point in (hip, knee, ankle)
        if point is not None and point.get("z") is not None
    ]
    left_knee = frame_landmark(frame, "left_knee")
    right_knee = frame_landmark(frame, "right_knee")
    left_ankle = frame_landmark(frame, "left_ankle")
    right_ankle = frame_landmark(frame, "right_ankle")
    return {
        "frame": frame_index,
        "target_side": target_side,
        "hip_side": hip_side,
        "knee_side": knee_side,
        "ankle_side": ankle_side,
        "value": 180.0 - angle,
        "hip": hip,
        "knee": knee,
        "ankle": ankle,
        "heel": heel,
        "foot_index": foot_index,
        "femur_length": _scaled_distance(hip, knee, width, height),
        "tibia_length": _scaled_distance(knee, ankle, width, height),
        "depth_spread": max(z_values) - min(z_values) if len(z_values) >= 2 else None,
        "knee_label_separation": (
            _scaled_distance(left_knee, right_knee, width, height)
            if _valid_point(left_knee) and _valid_point(right_knee)
            else None
        ),
        "ankle_label_separation": (
            _scaled_distance(left_ankle, right_ankle, width, height)
            if _valid_point(left_ankle) and _valid_point(right_ankle)
            else None
        ),
        "assignment_reconstructed": False,
        "min_visibility": min(
            float(point.get("visibility", 1.0))
            for point in (hip, knee, ankle)
            if point is not None
        ),
        "foot_support_y": median(
            float(point["y"])
            for point in (ankle, heel, foot_index)
            if _valid_point(point)
        ),
    }


def _reference_geometry(
    payload: dict[str, Any],
    side: str,
) -> tuple[float | None, float | None, float | None]:
    femur_lengths: list[float] = []
    tibia_lengths: list[float] = []
    depth_spreads: list[float] = []
    for frame_index in range(len(payload.get("frames", []))):
        sample = _candidate_sample(payload, frame_index, side, side)
        if sample is None or not -5.0 <= float(sample["value"]) <= GROSS_KNEE_FLEXION_TRIGGER_DEG:
            continue
        femur_lengths.append(float(sample["femur_length"]))
        tibia_lengths.append(float(sample["tibia_length"]))
        if sample["depth_spread"] is not None:
            depth_spreads.append(float(sample["depth_spread"]))
    return (
        median(femur_lengths) if femur_lengths else None,
        median(tibia_lengths) if tibia_lengths else None,
        median(depth_spreads) if depth_spreads else None,
    )


def _relative_error(value: float, reference: float | None) -> float:
    if reference is None or reference <= 0:
        return 0.0
    return abs(value - reference) / reference


def _sample_local_cost(
    sample: dict[str, Any],
    femur_reference: float | None,
    tibia_reference: float | None,
    max_foot_support_y: float,
) -> float:
    visibility_penalty = max(0.0, MIN_VISIBILITY + 0.25 - float(sample["min_visibility"])) * 4.0
    femur_error = _relative_error(float(sample["femur_length"]), femur_reference)
    tibia_error = _relative_error(float(sample["tibia_length"]), tibia_reference)
    depth_penalty = min(float(sample.get("depth_spread") or 0.0), 0.30)
    label_penalty = (
        (0.80 if sample["hip_side"] != sample["target_side"] else 0.0)
    )
    support_penalty = max(0.0, max_foot_support_y - float(sample["foot_support_y"])) * 16.0
    return (
        visibility_penalty
        + 4.0 * femur_error
        + 6.0 * tibia_error
        + 0.5 * depth_penalty
        + label_penalty
        + support_penalty
    )


def _transition_cost(
    previous: dict[str, Any],
    current: dict[str, Any],
    width: float,
    height: float,
) -> float:
    hip_motion = _scaled_distance(previous["hip"], current["hip"], width, height)
    knee_motion = _scaled_distance(previous["knee"], current["knee"], width, height)
    ankle_motion = _scaled_distance(previous["ankle"], current["ankle"], width, height)
    switches = sum(
        previous[f"{joint}_side"] != current[f"{joint}_side"]
        for joint in ("hip", "knee", "ankle")
    )
    return (
        2.0 * hip_motion
        + 4.0 * knee_motion
        + 4.0 * ankle_motion
        + JOINT_LABEL_SWITCH_PENALTY * switches
    )


def _assignment_key(sample: dict[str, Any]) -> str:
    return "/".join(
        str(sample[f"{joint}_side"])
        for joint in ("hip", "knee", "ankle")
    )


def _repair_gross_assignment(
    payload: dict[str, Any],
    side: str,
    frames: list[int],
) -> tuple[list[dict[str, Any]], dict[str, Any]]:
    """Reconstruct a suspicious stance from all hip, knee, and ankle label assignments."""
    other = _other_side(side)
    width = float(payload.get("width") or 1.0)
    height = float(payload.get("height") or 1.0)
    femur_reference, tibia_reference, _ = _reference_geometry(payload, side)
    candidates: list[dict[str, dict[str, Any]]] = []
    for frame_index in frames:
        frame_candidates: dict[str, dict[str, Any]] = {}
        for hip_side in (side, other):
            for knee_side in (side, other):
                for ankle_side in (side, other):
                    sample = _candidate_sample(
                        payload,
                        frame_index,
                        side,
                        ankle_side,
                        knee_side=knee_side,
                        hip_side=hip_side,
                    )
                    if sample is not None:
                        frame_candidates[_assignment_key(sample)] = sample
        candidates.append(frame_candidates)

    costs: list[dict[str, float]] = []
    previous_labels: list[dict[str, str | None]] = []
    for index, frame_candidates in enumerate(candidates):
        frame_costs: dict[str, float] = {}
        frame_previous: dict[str, str | None] = {}
        max_support_y = max(
            (float(sample["foot_support_y"]) for sample in frame_candidates.values()),
            default=0.0,
        )
        for label, sample in frame_candidates.items():
            local_cost = _sample_local_cost(
                sample,
                femur_reference,
                tibia_reference,
                max_support_y,
            )
            if index == 0:
                frame_costs[label] = local_cost
                frame_previous[label] = None
                continue
            options: list[tuple[float, str]] = []
            for previous_label, previous_cost in costs[index - 1].items():
                previous_sample = candidates[index - 1].get(previous_label)
                if previous_sample is None:
                    continue
                options.append(
                    (
                        previous_cost
                        + local_cost
                        + _transition_cost(
                            previous_sample,
                            sample,
                            width,
                            height,
                        ),
                        previous_label,
                    )
                )
            if options:
                frame_costs[label], frame_previous[label] = min(options)
        costs.append(frame_costs)
        previous_labels.append(frame_previous)

    if not costs or not costs[-1]:
        return [], {
            "triggered": True,
            "status": "failed",
            "reason": "no continuous visible hip-knee-ankle assignment was available",
            "swapped_ankle_frames": [],
        }

    label = min(costs[-1], key=costs[-1].get)
    path: list[str] = []
    for index in range(len(candidates) - 1, -1, -1):
        path.append(label)
        previous = previous_labels[index].get(label)
        if previous is None:
            break
        label = previous
    path.reverse()
    if len(path) != len(candidates):
        return [], {
            "triggered": True,
            "status": "failed",
            "reason": "assignment path did not cover the complete stance interval",
            "swapped_ankle_frames": [],
        }

    repaired = []
    for index, label in enumerate(path):
        sample = dict(candidates[index][label])
        sample["assignment_reconstructed"] = True
        repaired.append(sample)
    swapped_ankle_frames = [
        int(sample["frame"])
        for sample in repaired
        if str(sample["ankle_side"]) != side
    ]
    swapped_knee_frames = [
        int(sample["frame"])
        for sample in repaired
        if str(sample["knee_side"]) != side
    ]
    swapped_hip_frames = [
        int(sample["frame"])
        for sample in repaired
        if str(sample["hip_side"]) != side
    ]
    return repaired, {
        "triggered": True,
        "status": "repaired",
        "algorithm": "conditional full-chain dynamic programming over hip, knee, and ankle label assignments",
        "gross_trigger_threshold_deg": GROSS_KNEE_FLEXION_TRIGGER_DEG,
        "ambiguous_trigger_threshold_deg": AMBIGUOUS_KNEE_FLEXION_TRIGGER_DEG,
        "swapped_hip_frames": swapped_hip_frames,
        "swapped_knee_frames": swapped_knee_frames,
        "swapped_ankle_frames": swapped_ankle_frames,
        "swapped_frame_count": len(
            set(swapped_hip_frames + swapped_knee_frames + swapped_ankle_frames)
        ),
        "frame_assignments": [
            {
                "frame": int(sample["frame"]),
                "hip_side": str(sample["hip_side"]),
                "knee_side": str(sample["knee_side"]),
                "ankle_side": str(sample["ankle_side"]),
            }
            for sample in repaired
        ],
        "target_physical_leg": side,
    }


def _interpolated_value(values: list[float], rejected: set[int], index: int) -> float:
    previous = next((i for i in range(index - 1, -1, -1) if i not in rejected), None)
    following = next((i for i in range(index + 1, len(values)) if i not in rejected), None)
    if previous is not None and following is not None:
        fraction = (index - previous) / (following - previous)
        return values[previous] + fraction * (values[following] - values[previous])
    if previous is not None:
        return values[previous]
    if following is not None:
        return values[following]
    return median(values)


def _hampel_replace(
    samples: list[dict[str, Any]],
    femur_reference: float | None,
    tibia_reference: float | None,
    depth_reference: float | None,
) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    cleaned = [dict(sample) for sample in samples]
    rejected: dict[int, list[str]] = {}
    values = [float(sample["value"]) for sample in samples]
    for index, sample in enumerate(samples):
        window_start = max(0, index - 2)
        window_end = min(len(samples), index + 3)
        neighborhood = values[window_start:window_end]
        center = median(neighborhood)
        deviations = [abs(value - center) for value in neighborhood]
        mad = median(deviations)
        threshold = max(ANGLE_OUTLIER_MIN_DEG, 3.0 * 1.4826 * mad)
        persistent_neighbors = sum(
            abs(values[neighbor] - values[index]) <= ANGLE_PERSISTENCE_TOLERANCE_DEG
            for neighbor in range(window_start, window_end)
            if neighbor != index
        )
        femur_error = _relative_error(float(sample["femur_length"]), femur_reference)
        tibia_error = _relative_error(float(sample["tibia_length"]), tibia_reference)
        depth_limit = max(
            DEPTH_SEPARATION_MIN,
            3.0 * float(depth_reference or 0.0),
        )
        depth_outlier = (
            sample["depth_spread"] is not None
            and float(sample["depth_spread"]) > depth_limit
        )
        depth_rejection = depth_outlier and all(
            sample[f"{joint}_side"] == sample["target_side"]
            for joint in ("hip", "knee", "ankle")
        )
        angle_outlier = abs(values[index] - center) > threshold and persistent_neighbors < 2
        geometry_outlier = max(femur_error, tibia_error) > SEGMENT_LENGTH_DEVIATION_RATIO
        collapsed_knee_labels = (
            bool(sample.get("assignment_reconstructed"))
            and sample.get("knee_label_separation") is not None
            and float(sample["knee_label_separation"]) < JOINT_LABEL_OVERLAP_DISTANCE
            and values[index] >= 55.0
        )
        collapsed_ankle_labels = (
            bool(sample.get("assignment_reconstructed"))
            and sample.get("ankle_label_separation") is not None
            and float(sample["ankle_label_separation"]) < JOINT_LABEL_OVERLAP_DISTANCE
            and values[index] >= 55.0
        )
        abrupt_nonpersistent_change = False
        if 0 < index < len(values) - 1:
            abrupt_nonpersistent_change = (
                abs(values[index] - values[index - 1]) > ANGLE_OUTLIER_MIN_DEG
                and abs(values[index] - values[index + 1]) > ANGLE_OUTLIER_MIN_DEG
                and abs(values[index - 1] - values[index + 1])
                <= ANGLE_PERSISTENCE_TOLERANCE_DEG
            )
        if not any(
            (
                angle_outlier,
                geometry_outlier,
                depth_rejection,
                collapsed_knee_labels,
                collapsed_ankle_labels,
                abrupt_nonpersistent_change,
            )
        ):
            continue
        reasons: list[str] = []
        if angle_outlier:
            reasons.append("five-frame Hampel angle outlier")
        if abrupt_nonpersistent_change:
            reasons.append("angle changed by more than 15 degrees for only one frame")
        if geometry_outlier:
            if femur_error > SEGMENT_LENGTH_DEVIATION_RATIO:
                reasons.append("femur length deviated by more than 20 percent")
            if tibia_error > SEGMENT_LENGTH_DEVIATION_RATIO:
                reasons.append("tibia length deviated by more than 20 percent")
        if depth_rejection:
            reasons.append("hip-knee-ankle depth separation was inconsistent")
        if collapsed_knee_labels:
            reasons.append("left and right knee labels overlapped, so physical knee identity was unobservable")
        if collapsed_ankle_labels:
            reasons.append("left and right ankle labels overlapped, so physical ankle identity was unobservable")
        rejected[index] = reasons

    replacements: list[dict[str, Any]] = []
    rejected_indices = set(rejected)
    for index, reasons in rejected.items():
        replacement = _interpolated_value(values, rejected_indices, index)
        cleaned[index]["value"] = replacement
        replacements.append(
            {
                "frame": int(samples[index]["frame"]),
                "raw_value_deg": values[index],
                "replacement_value_deg": replacement,
                "replacement_method": "linear interpolation between nearest accepted samples",
                "reasons": reasons,
            }
        )
    return cleaned, replacements


def analyze_stance_knee_flexion(
    payload: dict[str, Any],
    side_leg: str,
    stance_phase: StancePhase,
) -> dict[str, Any] | None:
    """Return a cleaned stance peak while preserving one locked physical leg."""
    if stance_phase.toe_off < stance_phase.initial_contact:
        return None
    all_frames = list(range(stance_phase.initial_contact, stance_phase.toe_off + 1))
    raw_samples = [
        sample
        for frame_index in all_frames
        if (sample := _candidate_sample(payload, frame_index, side_leg, side_leg)) is not None
    ]
    if not raw_samples:
        return None

    raw_peak = max(raw_samples, key=lambda sample: float(sample["value"]))
    repair = {
        "triggered": False,
        "status": "not_needed",
        "gross_trigger_threshold_deg": GROSS_KNEE_FLEXION_TRIGGER_DEG,
        "ambiguous_trigger_threshold_deg": AMBIGUOUS_KNEE_FLEXION_TRIGGER_DEG,
        "trigger_reason": None,
        "swapped_hip_frames": [],
        "swapped_knee_frames": [],
        "swapped_ankle_frames": [],
        "swapped_frame_count": 0,
        "frame_assignments": [],
        "target_physical_leg": side_leg,
    }
    working_samples = raw_samples
    if float(raw_peak["value"]) >= AMBIGUOUS_KNEE_FLEXION_TRIGGER_DEG:
        repaired_samples, repair = _repair_gross_assignment(payload, side_leg, all_frames)
        repair["trigger_reason"] = (
            "raw stance peak reached gross threshold"
            if float(raw_peak["value"]) >= GROSS_KNEE_FLEXION_TRIGGER_DEG
            else "raw stance peak reached ambiguous-assignment review threshold"
        )
        if repaired_samples:
            working_samples = repaired_samples

    femur_reference, tibia_reference, depth_reference = _reference_geometry(payload, side_leg)
    cleaned_samples, replacements = _hampel_replace(
        working_samples,
        femur_reference,
        tibia_reference,
        depth_reference,
    )
    analysis_samples = cleaned_samples[1:-1] if len(cleaned_samples) >= 5 else cleaned_samples
    if not analysis_samples:
        return None
    peak = max(
        analysis_samples,
        key=lambda sample: (
            float(sample["value"]),
            -abs(int(sample["frame"]) - int(raw_peak["frame"])),
        ),
    )
    return {
        "initial_contact_frame": stance_phase.initial_contact,
        "toe_off_frame": stance_phase.toe_off,
        "frame": int(peak["frame"]),
        "value_deg": float(peak["value"]),
        "raw_peak_frame": int(raw_peak["frame"]),
        "raw_peak_value_deg": float(raw_peak["value"]),
        "endpoint_frames_excluded": len(cleaned_samples) >= 5,
        "repair": repair,
        "filter_replacements": replacements,
        "cleaned_frame_values": [
            {"frame": int(sample["frame"]), "value_deg": float(sample["value"])}
            for sample in cleaned_samples
        ],
    }


def detect_midstance(payload: dict[str, Any], side_leg: str, stance_phase: StancePhase) -> int | None:
    """Return the cleaned peak-knee-flexion frame inside one stance interval."""
    analysis = analyze_stance_knee_flexion(payload, side_leg, stance_phase)
    return int(analysis["frame"]) if analysis is not None else None


def pelvis_height_at_frame(payload: dict[str, Any], frame_index: int) -> float | None:
    """Return pelvis center y; larger image y means lower pelvis/COM proxy."""
    frame = payload["frames"][frame_index]
    pelvis = midpoint_2d(frame_landmark(frame, "left_hip"), frame_landmark(frame, "right_hip"))
    return None if pelvis is None else float(pelvis["y"])


def detect_pelvis_low_midstance(payload: dict[str, Any], stance_phase: StancePhase) -> int | None:
    """Return the alternate lowest-pelvis frame inside one stance interval."""
    if stance_phase.toe_off < stance_phase.initial_contact:
        return None
    values = [
        (frame_index, pelvis_height_at_frame(payload, frame_index))
        for frame_index in range(stance_phase.initial_contact, stance_phase.toe_off + 1)
    ]
    valid_values = [(frame_index, value) for frame_index, value in values if value is not None]
    return max(valid_values, key=lambda item: item[1])[0] if valid_values else None


def detect_pelvis_low_midstance_frames(
    payload: dict[str, Any],
    side_leg: str,
    initial_contacts: list[int] | None = None,
    toe_off_frames: list[int] | None = None,
) -> list[int]:
    """Return alternate pelvis-low frames; this is not the default midstance."""
    contacts = initial_contacts or detect_initial_contact_frames(payload, side_leg)
    if toe_off_frames is None:
        toe_off_frames = detect_toe_off_frames(payload, side_leg, contacts)
    phases = create_stance_phases(contacts, toe_off_frames)
    return [frame for frame in (detect_pelvis_low_midstance(payload, phase) for phase in phases) if frame is not None]


def detect_midstance_frames(
    payload: dict[str, Any],
    side_leg: str,
    initial_contacts: list[int] | None = None,
    toe_off_frames: list[int] | None = None,
) -> list[int]:
    """Return midstance frames, defined as max knee flexion within stance."""
    contacts = initial_contacts or detect_initial_contact_frames(payload, side_leg)
    if toe_off_frames is None:
        toe_off_frames = detect_toe_off_frames(payload, side_leg, contacts)
    phases = create_stance_phases(contacts, toe_off_frames)
    return [frame for frame in (detect_midstance(payload, side_leg, phase) for phase in phases) if frame is not None]


def add_midstance_to_phases(payload: dict[str, Any], side_leg: str, phases: list[StancePhase]) -> list[StancePhase]:
    """Return stance phases with midstance frames filled in."""
    return [replace(phase, midstance=detect_midstance(payload, side_leg, phase)) for phase in phases]
