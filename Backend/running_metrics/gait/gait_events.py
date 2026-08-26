"""Temporal gait event detection."""

from __future__ import annotations

from statistics import median
from typing import Any

from running_metrics.config import MIN_VISIBILITY
from running_metrics.gait.foot_signals import visible_body_height
from running_metrics.gait.models import StancePhase
from running_metrics.gait.stance_detection import (
    detect_bilateral_initial_contacts,
    detect_toe_offs_for_contacts,
)
from running_metrics.landmark_schema import frame_landmark
from running_metrics.side_view import choose_side_leg

STARTUP_EXCLUSION_FRAMES = 5
SWING_SUSTAINED_FRAMES = 2


def percentile(values: list[float], q: float) -> float:
    """Return a simple percentile from a non-empty list."""
    if not values:
        return 0.0
    ordered = sorted(values)
    index = min(max(int(round((len(ordered) - 1) * q)), 0), len(ordered) - 1)
    return ordered[index]


def _cluster_frames(y_values: list[tuple[int, float]], threshold: float, *, strict: bool = False) -> list[list[int]]:
    clusters: list[list[int]] = []
    for frame_index, y_value in y_values:
        if y_value < threshold or (strict and y_value == threshold):
            continue
        if clusters and frame_index <= clusters[-1][-1] + 1:
            clusters[-1].append(frame_index)
        else:
            clusters.append([frame_index])
    return clusters


def detect_foot_strike_frames(payload: dict[str, Any], side_leg: str) -> list[int]:
    """Estimate legacy foot-strike frames from high near-side heel-y clusters."""
    heel_name = f"{side_leg}_heel"
    y_values: list[tuple[int, float]] = []
    for index, frame in enumerate(payload.get("frames", [])):
        heel = frame_landmark(frame, heel_name)
        if heel is not None and heel.get("visibility", 1.0) >= MIN_VISIBILITY:
            y_values.append((index, float(heel["y"])))
    if not y_values:
        return []

    threshold = percentile([y for _, y in y_values], 0.95)
    clusters = _cluster_frames(y_values, threshold)
    candidate_count = sum(len(cluster) for cluster in clusters)
    if len(clusters) <= 1 and candidate_count > len(y_values) * 0.5:
        clusters = _cluster_frames(y_values, threshold, strict=True)
    return [cluster[len(cluster) // 2] for cluster in clusters]


def _valid_motion_landmark(frame: dict[str, Any], name: str) -> dict[str, Any] | None:
    point = frame_landmark(frame, name)
    if point is None or point.get("visibility", 1.0) < MIN_VISIBILITY:
        return None
    return point if "x" in point and "y" in point else None


def _motion_signal(payload: dict[str, Any], side_leg: str) -> list[dict[str, float | int | bool | None]]:
    """Build foot motion from ankle, heel, and foot index landmarks."""
    body_height = visible_body_height(payload)
    signal: list[dict[str, float | int | bool | None]] = []
    for frame_index, frame in enumerate(payload.get("frames", [])):
        points = [
            _valid_motion_landmark(frame, f"{side_leg}_ankle"),
            _valid_motion_landmark(frame, f"{side_leg}_heel"),
            _valid_motion_landmark(frame, f"{side_leg}_foot_index"),
        ]
        visible = [point for point in points if point is not None]
        contact_points = [point for point in points[1:] if point is not None]
        if not visible or not contact_points:
            signal.append({"frame": frame_index, "valid": False, "x": None, "y": None, "vx": None, "vy": None, "ay": None})
            continue
        signal.append(
            {
                "frame": frame_index,
                "valid": True,
                "x": sum(float(point["x"]) for point in visible) / len(visible),
                "y": max(float(point["y"]) for point in contact_points),
                "vx": None,
                "vy": None,
                "ay": None,
            }
        )

    for index, item in enumerate(signal):
        previous = signal[index - 1] if index > 0 else None
        if previous and previous.get("valid") and item.get("valid"):
            item["vx"] = (float(item["x"]) - float(previous["x"])) / body_height
            item["vy"] = (float(item["y"]) - float(previous["y"])) / body_height
        if previous and previous.get("vy") is not None and item.get("vy") is not None:
            item["ay"] = float(item["vy"]) - float(previous["vy"])
    return signal


def _estimate_backward_sign(signal: list[dict[str, float | int | bool | None]]) -> int:
    """Estimate stance-direction foot motion from low-foot frames."""
    y_values = [float(item["y"]) for item in signal if item.get("valid") and item.get("y") is not None]
    if not y_values:
        return -1
    low_threshold = percentile(y_values, 0.65)
    stance_vx = [
        float(item["vx"])
        for item in signal
        if item.get("valid") and item.get("vx") is not None and item.get("y") is not None and float(item["y"]) >= low_threshold
    ]
    if not stance_vx:
        return -1
    return 1 if median(stance_vx) > 0 else -1


def _motion_states(
    signal: list[dict[str, float | int | bool | None]],
    low_region_y: float,
    backward_sign: int,
    stable_y_tolerance: float,
    descent_threshold: float,
    backward_threshold: float,
) -> tuple[list[str], list[bool], list[int | None]]:
    """Track UNKNOWN -> SWING -> DESCENDING -> STANCE from foot motion."""
    swing_evidence: list[bool] = []
    for item in signal:
        if not item.get("valid") or item.get("y") is None or item.get("vx") is None:
            swing_evidence.append(False)
            continue
        clearly_above_low = float(item["y"]) < low_region_y + stable_y_tolerance * 3.0
        moving_forward = backward_sign * float(item["vx"]) < -backward_threshold
        swing_evidence.append(clearly_above_low and moving_forward)

    states: list[str] = []
    descending: list[bool] = [False] * len(signal)
    swing_starts: list[int | None] = [None] * len(signal)
    state = "unknown"
    swing_start_frame: int | None = None

    for frame_index, item in enumerate(signal):
        previous_state = state
        if not item.get("valid") or item.get("y") is None:
            states.append(state)
            swing_starts[frame_index] = swing_start_frame
            continue

        recent_swing_count = sum(
            1
            for index in range(max(0, frame_index - SWING_SUSTAINED_FRAMES + 1), frame_index + 1)
            if swing_evidence[index]
        )
        sustained_swing = recent_swing_count >= SWING_SUSTAINED_FRAMES
        vy = float(item["vy"]) if item.get("vy") is not None else None
        y = float(item["y"])
        near_low_region = y >= low_region_y - stable_y_tolerance * 3.0
        stance_like = y >= low_region_y - stable_y_tolerance and (
            vy is None or abs(vy) <= descent_threshold * 1.5 or vy < 0
        )

        if sustained_swing:
            if previous_state != "swing":
                swing_start_frame = frame_index - SWING_SUSTAINED_FRAMES + 1
            state = "swing"
        elif previous_state in {"swing", "descending"} and vy is not None and vy > descent_threshold and near_low_region:
            state = "descending"
            descending[frame_index] = True
        elif previous_state == "descending" and stance_like:
            state = "stance"
        elif previous_state == "stance":
            state = "stance"
        else:
            state = previous_state

        states.append(state)
        swing_starts[frame_index] = swing_start_frame

    return states, descending, swing_starts


def _motion_contact_frames(
    signal: list[dict[str, float | int | bool | None]],
    body_height: float,
    lookahead_frames: int = 4,
    min_interval_frames: int = 8,
) -> list[int]:
    """Detect initial contact as airborne descent transitioning into supported backward motion."""
    valid_y = [float(item["y"]) for item in signal if item.get("valid") and item.get("y") is not None]
    if len(valid_y) < lookahead_frames + 3:
        return []

    low_region_y = percentile(valid_y, 0.70)
    backward_sign = _estimate_backward_sign(signal)
    descent_threshold = 0.01
    deceleration_threshold = 0.008
    backward_threshold = 0.004
    stable_y_tolerance = max(0.025, 0.015 / max(body_height, 1e-6))
    states, descending, swing_starts = _motion_states(
        signal,
        low_region_y,
        backward_sign,
        stable_y_tolerance,
        descent_threshold,
        backward_threshold,
    )
    contacts: list[int] = []
    last_contact = -min_interval_frames

    for frame_index in range(max(2, STARTUP_EXCLUSION_FRAMES), len(signal) - lookahead_frames):
        item = signal[frame_index]
        if not item.get("valid") or item.get("y") is None:
            continue
        if frame_index - last_contact < min_interval_frames:
            continue

        previous_state = states[frame_index - 1] if frame_index > 0 else "unknown"
        was_descending = previous_state in {"swing", "descending"} and any(
            descending[k] for k in range(max(0, frame_index - 2), frame_index + 1)
        )
        vertical_deceleration = item.get("ay") is not None and float(item["ay"]) < -deceleration_threshold
        slowed_downward = item.get("vy") is not None and abs(float(item["vy"])) <= descent_threshold * 1.5
        recent_and_future = [
            signal[k]
            for k in range(max(0, frame_index - 2), min(len(signal), frame_index + lookahead_frames + 1))
            if signal[k].get("valid") and signal[k].get("y") is not None
        ]
        if not recent_and_future:
            continue
        local_low_y = max(float(sample["y"]) for sample in recent_and_future)
        near_lowest = float(item["y"]) >= low_region_y and float(item["y"]) >= local_low_y - stable_y_tolerance

        future = [
            signal[k]
            for k in range(frame_index + 1, frame_index + lookahead_frames + 1)
            if signal[k].get("valid") and signal[k].get("x") is not None and signal[k].get("y") is not None
        ]
        if len(future) < 2:
            continue
        future_y = [float(sample["y"]) for sample in future]
        future_vx = [float(sample["vx"]) for sample in future if sample.get("vx") is not None]
        future_vy = [float(sample["vy"]) for sample in future if sample.get("vy") is not None]
        stable_height = max(future_y + [float(item["y"])]) - min(future_y + [float(item["y"])]) <= stable_y_tolerance * 2.0
        backward_motion = sum(1 for vx in future_vx if backward_sign * vx > backward_threshold) >= 2
        does_not_resume_downward = not future_vy or max(future_vy) <= descent_threshold * 2.0

        if was_descending and (vertical_deceleration or slowed_downward) and near_lowest and stable_height and backward_motion and does_not_resume_downward:
            transition_start = frame_index
            swing_start_frame = swing_starts[frame_index]
            while (
                swing_start_frame is not None
                and transition_start > swing_start_frame
                and transition_start > STARTUP_EXCLUSION_FRAMES
                and descending[transition_start - 1]
            ):
                transition_start -= 1
            contacts.append(transition_start)
            last_contact = transition_start
    return contacts


def detect_toe_offs(signal: list[dict[str, float | int | bool | None]], initial_contacts: list[int]) -> list[int]:
    """Return toe-off frames from foot motion after each initial contact."""
    toe_offs: list[int] = []
    valid_y = [float(item["y"]) for item in signal if item.get("valid") and item.get("y") is not None]
    if not valid_y:
        return toe_offs
    low_region_y = percentile(valid_y, 0.65)
    body_y_tolerance = 0.035
    rise_threshold = 0.01
    for index, contact in enumerate(initial_contacts):
        next_contact = initial_contacts[index + 1] if index + 1 < len(initial_contacts) else len(signal) - 1
        search_end = max(contact, next_contact - 1)
        toe_off = contact
        for frame_index in range(contact + 1, search_end + 1):
            item = signal[frame_index]
            if not item.get("valid") or item.get("y") is None:
                continue
            rose_from_low_region = float(item["y"]) < low_region_y - body_y_tolerance
            moving_up = item.get("vy") is not None and float(item["vy"]) < -rise_threshold
            if rose_from_low_region or moving_up:
                break
            toe_off = frame_index
        toe_offs.append(toe_off)
    return toe_offs


def detect_toe_off_frames(payload: dict[str, Any], side_leg: str | None, initial_contacts: list[int]) -> list[int]:
    """Detect toe-off frames from motion after each initial contact."""
    side = choose_side_leg(payload, side_leg)
    return detect_toe_offs_for_contacts(payload, side, initial_contacts)


def create_stance_phases(initial_contacts: list[int], toe_offs: list[int]) -> list[StancePhase]:
    """Pair initial-contact and toe-off frames into stance intervals."""
    return [
        StancePhase(initial_contact=contact, toe_off=toe_off)
        for contact, toe_off in zip(initial_contacts, toe_offs)
        if toe_off > contact
    ]


def detect_lowest_foot_strike_frames(
    payload: dict[str, Any],
    side_leg: str,
) -> list[int]:
    """Return the local lowest foot frame around each motion-based initial contact."""
    side = choose_side_leg(payload, side_leg)
    signal = _motion_signal(payload, side)
    contacts = detect_initial_contact_frames(payload, side)
    frames: list[int] = []
    for contact in contacts:
        window = [
            item
            for item in signal[contact : min(len(signal), contact + 6)]
            if item.get("valid") and item.get("y") is not None
        ]
        if window:
            lowest_y = max(float(item["y"]) for item in window)
            frames.append(int(next(item["frame"] for item in window if float(item["y"]) >= lowest_y - 0.005)))
    return frames


def detect_initial_contact_frames(
    payload: dict[str, Any],
    side_leg: str | None,
    search_back_frames: int = 3,
) -> list[int]:
    """Detect initial contact from foot motion."""
    side = choose_side_leg(payload, side_leg)
    contacts, _ = detect_bilateral_initial_contacts(payload)[side]
    return contacts
