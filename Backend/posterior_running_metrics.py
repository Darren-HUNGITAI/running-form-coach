"""Public demo posterior-view running metrics.

This module is the deployable backend adapter for the two user-facing rear
metrics.  It accepts normalized MediaPipe landmark JSON and deliberately does
not read video or invoke a pose model, which keeps the algorithm seam
deterministic and independently testable.
"""

from __future__ import annotations

import math
from copy import deepcopy
from statistics import median
from typing import Any, Iterable

from posterior_metric_thresholds import (
    PELVIC_SIDE_DIFFERENCE_DEG,
    PERSISTENCE_RATIO,
    TRUNK_CRITICAL,
    TRUNK_WARNING,
)
from posterior_view_scoring import calculate_posterior_view_form_score


POSTERIOR_ENVELOPE_VERSION = "public-demo-v1"
PELVIC_TILT_ALGORITHM_VERSION = "public-demo-v1"
TRUNK_ROTATION_ALGORITHM_VERSION = "public-demo-v1"
THRESHOLD_VERSION = "public-demo-v1"
INTERPRETATION_VERSION = "public-demo-v1"
CONTRACT_VERSION = "public-demo-v1"
REAR_EVENT_DETECTOR_ROUTE = "rear_forced_by_pelvic_api"

MIN_VISIBILITY = 0.5
MAX_INTERPOLATION_GAP_FRAMES = 5
INTERPOLATION_CONFIDENCE_FACTOR = 0.8
MEDIAN_WINDOW = 3
SAVGOL_WINDOW = 7
SAVGOL_POLYORDER = 2
EMA_ALPHA = 0.35

MIN_VALID_FRAME_RATIO = 0.85
MIN_VALID_STANCE_SAMPLES = 7
MIN_VALID_STANCE_SAMPLES_PER_SIDE = 3
PELVIC_ATTENTION_DEG = 7.5
PELVIC_DESCRIPTIVE_REFERENCE_DEG = (3.0, 7.0)
TRUNK_NEUTRAL_BAND = 0.01

CONTACT_SETTINGS = {
    "ground_quantile": 0.9,
    "ground_window_frames": 15,
    "ground_band": 0.018,
    "velocity_epsilon": 0.006,
    "min_event_interval_frames": 6,
    "toe_off_band_multiplier": 2.0,
    "rear_min_contact_interval_seconds": 0.45,
    "rear_min_stance_ratio": 0.25,
    "rear_max_stance_ratio": 0.55,
}

GAIT_CYCLE_SETTINGS = {
    "min_duration_seconds": 0.35,
    "max_duration_seconds": 1.8,
}

_REQUIRED_LANDMARKS = (
    "left_shoulder",
    "right_shoulder",
    "left_hip",
    "right_hip",
    "left_heel",
    "right_heel",
    "left_ankle",
    "right_ankle",
    "left_foot_index",
    "right_foot_index",
)

_LANDMARK_NAMES_BY_ID = {
    11: "left_shoulder",
    12: "right_shoulder",
    23: "left_hip",
    24: "right_hip",
    27: "left_ankle",
    28: "right_ankle",
    29: "left_heel",
    30: "right_heel",
    31: "left_foot_index",
    32: "right_foot_index",
}


def _mean(values: Iterable[float]) -> float | None:
    selected = [float(value) for value in values]
    return sum(selected) / len(selected) if selected else None


def _percentile(values: Iterable[float], q: float) -> float | None:
    ordered = sorted(float(value) for value in values)
    if not ordered:
        return None
    rank = max(0.0, min(1.0, q)) * (len(ordered) - 1)
    lower = int(rank)
    upper = min(lower + 1, len(ordered) - 1)
    fraction = rank - lower
    return ordered[lower] + (ordered[upper] - ordered[lower]) * fraction


def _frame_landmark(
    frame: dict[str, Any],
    landmark_name: str,
) -> dict[str, Any] | None:
    for landmark in frame.get("landmarks", []):
        if landmark.get("name") == landmark_name:
            return landmark
    return None


def _frame_time_ms(
    frame: dict[str, Any],
    *,
    frame_index: int | None = None,
    fps: float | None = None,
    quantize_ms: bool = False,
) -> float | None:
    value: float | None = None
    if "timestamp_ms" in frame:
        value = float(frame["timestamp_ms"])
    elif "timestamp_sec" in frame:
        value = float(frame["timestamp_sec"]) * 1000.0
    elif frame_index is not None and fps is not None and fps > 0.0:
        value = frame_index * 1000.0 / fps
    if value is None:
        return None
    return float(int(value)) if quantize_ms else value


def _valid_point(point: dict[str, Any] | None) -> bool:
    return (
        point is not None
        and "x" in point
        and "y" in point
        and float(point.get("visibility", 1.0)) >= MIN_VISIBILITY
    )


def _distance_2d(
    first: dict[str, Any] | None,
    second: dict[str, Any] | None,
) -> float | None:
    if not _valid_point(first) or not _valid_point(second):
        return None
    assert first is not None and second is not None
    return math.hypot(
        float(second["x"]) - float(first["x"]),
        float(second["y"]) - float(first["y"]),
    )


def _validate_payload(payload: dict[str, Any]) -> None:
    errors = []
    if not payload.get("video_id"):
        errors.append("video_id is required")
    if "fps" not in payload:
        errors.append("fps is required")
    if not isinstance(payload.get("frames"), list):
        errors.append("frames must be a list")
    else:
        for index, frame in enumerate(payload["frames"]):
            if "frame_index" not in frame:
                errors.append(f"frames[{index}].frame_index is required")
            if not isinstance(frame.get("landmarks"), list):
                errors.append(f"frames[{index}].landmarks must be a list")
    if errors:
        raise ValueError("Invalid landmark payload: " + "; ".join(errors))


def _named_landmarks(frame: dict[str, Any]) -> dict[str, dict[str, Any]]:
    mapped: dict[str, dict[str, Any]] = {}
    for position, point in enumerate(frame.get("landmarks", [])):
        name = point.get("name")
        if name not in _REQUIRED_LANDMARKS:
            landmark_id = int(point.get("id", position))
            name = _LANDMARK_NAMES_BY_ID.get(landmark_id)
            if name is None:
                continue
            point["id"] = landmark_id
            point["name"] = name
        point.setdefault("visibility", 1.0)
        mapped[str(name)] = point
    return mapped


def _interpolate_landmarks(frames: list[dict[str, Any]]) -> int:
    maps = [_named_landmarks(frame) for frame in frames]
    interpolated_count = 0
    for name in _REQUIRED_LANDMARKS:
        valid = [
            index
            for index, mapping in enumerate(maps)
            if name in mapping
            and float(mapping[name].get("visibility", 1.0)) >= MIN_VISIBILITY
        ]
        for start, end in zip(valid, valid[1:]):
            gap = end - start - 1
            if gap <= 0 or gap > MAX_INTERPOLATION_GAP_FRAMES:
                continue
            left = maps[start][name]
            right = maps[end][name]
            confidence = (
                min(
                    float(left.get("visibility", 1.0)),
                    float(right.get("visibility", 1.0)),
                )
                * INTERPOLATION_CONFIDENCE_FACTOR
            )
            for offset in range(1, gap + 1):
                ratio = offset / (gap + 1)
                point = {
                    "name": name,
                    "x": float(left["x"])
                    + (float(right["x"]) - float(left["x"])) * ratio,
                    "y": float(left["y"])
                    + (float(right["y"]) - float(left["y"])) * ratio,
                    "z": float(left.get("z", 0.0))
                    + (float(right.get("z", 0.0)) - float(left.get("z", 0.0)))
                    * ratio,
                    "visibility": confidence,
                    "presence": min(
                        float(left.get("presence", 1.0)),
                        float(right.get("presence", 1.0)),
                    )
                    * INTERPOLATION_CONFIDENCE_FACTOR,
                    "interpolated": True,
                }
                maps[start + offset][name] = point
                interpolated_count += 1
    for frame, mapping in zip(frames, maps):
        frame["landmarks"] = list(mapping.values())
    return interpolated_count


def _contiguous_ranges(values: list[float | None]) -> list[tuple[int, int]]:
    ranges: list[tuple[int, int]] = []
    start: int | None = None
    for index, value in enumerate(values + [None]):
        if value is not None and start is None:
            start = index
        elif value is None and start is not None:
            ranges.append((start, index))
            start = None
    return ranges


def _smooth_values(values: list[float | None]) -> list[float | None]:
    radius = MEDIAN_WINDOW // 2
    smoothed = list(values)
    for index, value in enumerate(values):
        if value is None:
            continue
        local = [
            item
            for item in values[max(0, index - radius) : index + radius + 1]
            if item is not None
        ]
        smoothed[index] = float(median(local))

    try:
        from scipy.signal import savgol_filter
    except ImportError:
        savgol_filter = None

    if savgol_filter is not None:
        for start, end in _contiguous_ranges(smoothed):
            run = smoothed[start:end]
            if len(run) >= SAVGOL_WINDOW and SAVGOL_WINDOW > SAVGOL_POLYORDER:
                filtered = savgol_filter(
                    run,
                    SAVGOL_WINDOW,
                    SAVGOL_POLYORDER,
                    mode="interp",
                )
                smoothed[start:end] = [float(item) for item in filtered]
    else:
        for start, end in _contiguous_ranges(smoothed):
            run = smoothed[start:end]
            if not run:
                continue
            previous = run[0]
            for index in range(start + 1, end):
                current = smoothed[index]
                if current is not None and previous is not None:
                    previous = EMA_ALPHA * current + (1.0 - EMA_ALPHA) * previous
                    smoothed[index] = previous
    return smoothed


def clean_landmark_payload(payload: dict[str, Any]) -> dict[str, Any]:
    """Apply the v0.4.1 visibility, interpolation and smoothing policy."""
    cleaned = deepcopy(payload)
    frames = cleaned.get("frames", [])
    interpolated_count = _interpolate_landmarks(frames)
    maps = [_named_landmarks(frame) for frame in frames]
    for name in _REQUIRED_LANDMARKS:
        for coordinate in ("x", "y", "z"):
            values = []
            for mapping in maps:
                point = mapping.get(name)
                valid = (
                    point is not None
                    and float(point.get("visibility", 1.0)) >= MIN_VISIBILITY
                )
                values.append(
                    float(point.get(coordinate, 0.0)) if valid and point else None
                )
            for mapping, value in zip(maps, _smooth_values(values)):
                if value is not None and name in mapping:
                    mapping[name][coordinate] = value
    for frame, mapping in zip(frames, maps):
        frame["landmarks"] = list(mapping.values())
    cleaned["preprocessing"] = {
        "interpolated_landmark_count": interpolated_count,
        "max_interpolation_gap_frames": MAX_INTERPOLATION_GAP_FRAMES,
        "median_window": MEDIAN_WINDOW,
        "savgol_window": SAVGOL_WINDOW,
    }
    return cleaned


def _prepare_payload(
    payload: dict[str, Any],
    preprocess: bool,
) -> dict[str, Any]:
    _validate_payload(payload)
    return clean_landmark_payload(payload) if preprocess else deepcopy(payload)


def _rear_foot_sample(
    frame: dict[str, Any],
    side: str,
) -> dict[str, Any] | None:
    """Use the ankle plus either visible distal foot point for rear timing."""
    ankle = _frame_landmark(frame, f"{side}_ankle")
    distal = [
        _frame_landmark(frame, f"{side}_heel"),
        _frame_landmark(frame, f"{side}_foot_index"),
    ]
    visible_distal = [point for point in distal if _valid_point(point)]
    if not _valid_point(ankle) or not visible_distal:
        return None
    assert ankle is not None
    present = [ankle, *visible_distal]
    return {
        "y": max(float(point["y"]) for point in present),
        "quality": min(float(point.get("visibility", 1.0)) for point in present),
        "interpolated": any(bool(point.get("interpolated")) for point in present),
    }


def _ground_levels(
    samples: list[dict[str, Any] | None],
) -> list[float | None]:
    radius = max(1, int(CONTACT_SETTINGS["ground_window_frames"]) // 2)
    result = []
    for index, sample in enumerate(samples):
        local = [
            float(item["y"])
            for item in samples[
                max(0, index - radius) : index + radius + 1
            ]
            if item is not None
        ]
        result.append(
            _percentile(local, float(CONTACT_SETTINGS["ground_quantile"]))
            if sample is not None and local
            else None
        )
    return result


def _rear_contact_events(
    payload: dict[str, Any],
    side: str,
) -> list[dict[str, Any]]:
    """Find separated rear-view initial contacts without a toe-off reset."""
    frames = payload.get("frames", [])
    samples = [_rear_foot_sample(frame, side) for frame in frames]
    grounds = _ground_levels(samples)
    band = float(CONTACT_SETTINGS["ground_band"])
    epsilon = float(CONTACT_SETTINGS["velocity_epsilon"])
    fps = float(payload.get("fps") or 30.0)
    minimum_interval = max(
        2,
        math.ceil(
            fps
            * float(CONTACT_SETTINGS["rear_min_contact_interval_seconds"])
        ),
    )
    candidates: list[tuple[float, int, dict[str, Any], float]] = []

    for index in range(1, max(1, len(frames) - 1)):
        sample = samples[index]
        previous = samples[index - 1]
        following = samples[index + 1] if index + 1 < len(samples) else None
        ground = grounds[index]
        if (
            sample is None
            or previous is None
            or following is None
            or ground is None
        ):
            continue
        y = float(sample["y"])
        velocity_before = y - float(previous["y"])
        velocity_after = float(following["y"]) - y
        local_maximum = y >= float(previous["y"]) and y >= float(following["y"])
        direction_change = (
            velocity_before >= -epsilon and velocity_after <= epsilon
        )
        near_ground = y >= ground - band
        if not (near_ground and local_maximum and direction_change):
            continue
        prominence = max(
            0.0,
            y - min(float(previous["y"]), float(following["y"])),
        )
        candidates.append((y + prominence, index, sample, prominence))

    selected: list[tuple[float, int, dict[str, Any], float]] = []
    for candidate in candidates:
        if not selected or candidate[1] - selected[-1][1] >= minimum_interval:
            selected.append(candidate)
        elif candidate[0] > selected[-1][0]:
            selected[-1] = candidate

    events: list[dict[str, Any]] = []
    for _, index, sample, prominence in selected:
        confidence = min(
            1.0,
            0.65 * float(sample["quality"])
            + 0.20 * min(1.0, prominence / max(band, 1e-9))
            + 0.15,
        )
        if sample["interpolated"]:
            confidence *= INTERPOLATION_CONFIDENCE_FACTOR
        events.append(
            {
                "event_type": "initial_contact",
                "side": side,
                "frame_index": int(frames[index].get("frame_index", index)),
                "timestamp_ms": _frame_time_ms(
                    frames[index],
                    frame_index=int(frames[index].get("frame_index", index)),
                    fps=fps,
                    quantize_ms=True,
                ),
                "confidence": round(confidence, 6),
                "landmark_quality": round(float(sample["quality"]), 6),
                "interpolated": bool(sample["interpolated"]),
                "state_transition": "REAR_NEAR_GROUND_PEAK->INITIAL_CONTACT",
            }
        )
    return events


def _rear_toe_off_events(
    payload: dict[str, Any],
    side: str,
    contacts: list[dict[str, Any]],
) -> list[dict[str, Any]]:
    """Find rear-view toe-off from sustained vertical rise within one stride."""
    frames = payload.get("frames", [])
    if len(contacts) < 2 or len(frames) < 5:
        return []
    frame_positions = {
        int(frame.get("frame_index", position)): position
        for position, frame in enumerate(frames)
    }
    contact_positions = [
        frame_positions[int(event["frame_index"])]
        for event in contacts
        if int(event["frame_index"]) in frame_positions
    ]
    if len(contact_positions) < 2:
        return []
    fps = float(payload.get("fps") or 0.0)
    samples = [_rear_foot_sample(frame, side) for frame in frames]
    periods = [
        later - earlier
        for earlier, later in zip(contact_positions, contact_positions[1:])
        if later > earlier
    ]
    typical_period = median(periods)
    toe_offs: list[dict[str, Any]] = []

    for contact_index, contact in enumerate(contact_positions):
        next_contact = (
            contact_positions[contact_index + 1]
            if contact_index + 1 < len(contact_positions)
            else len(frames) - 1
        )
        local_period = (
            next_contact - contact
            if contact_index + 1 < len(contact_positions)
            else typical_period
        )
        minimum_ratio = float(CONTACT_SETTINGS["rear_min_stance_ratio"])
        maximum_ratio = float(CONTACT_SETTINGS["rear_max_stance_ratio"])
        search_start = contact + max(2, math.ceil(minimum_ratio * local_period))
        search_end = min(
            len(frames) - 4,
            next_contact - 3,
            contact + round(maximum_ratio * local_period),
        )
        scored: list[tuple[float, int]] = []
        for probe in range(search_start, search_end + 1):
            previous = [
                samples[index]
                for index in range(probe - 2, probe + 1)
                if samples[index] is not None
            ]
            future = [
                samples[index]
                for index in range(probe + 1, probe + 4)
                if samples[index] is not None
            ]
            if len(previous) < 2 or len(future) < 2:
                continue
            ascent = median(float(sample["y"]) for sample in previous) - median(
                float(sample["y"]) for sample in future
            )
            scored.append((ascent, probe))
        if not scored:
            continue
        strongest_probe = max(scored)[1]
        minimum_duration = max(2, math.ceil(minimum_ratio * local_period))
        toe_off_position = max(contact + minimum_duration, strongest_probe - 2)
        sample = samples[toe_off_position]
        if sample is None:
            continue
        confidence = float(sample["quality"])
        if sample["interpolated"]:
            confidence *= INTERPOLATION_CONFIDENCE_FACTOR
        toe_offs.append(
            {
                "event_type": "toe_off",
                "side": side,
                "frame_index": int(
                    frames[toe_off_position].get("frame_index", toe_off_position)
                ),
                "timestamp_ms": _frame_time_ms(
                    frames[toe_off_position],
                    frame_index=int(
                        frames[toe_off_position].get(
                            "frame_index",
                            toe_off_position,
                        )
                    ),
                    fps=fps,
                    quantize_ms=True,
                ),
                "confidence": round(confidence, 6),
                "landmark_quality": round(float(sample["quality"]), 6),
                "interpolated": bool(sample["interpolated"]),
                "state_transition": "STANCE->SUSTAINED_VERTICAL_RISE->SWING",
            }
        )
    return toe_offs


def detect_rear_contact_events(payload: dict[str, Any]) -> list[dict[str, Any]]:
    """Detect rear-view bilateral initial-contact and toe-off events."""
    events = _rear_contact_events(payload, "left")
    events.extend(_rear_contact_events(payload, "right"))
    for side in ("left", "right"):
        contacts = [
            event
            for event in events
            if event["side"] == side
            and event["event_type"] == "initial_contact"
        ]
        events.extend(_rear_toe_off_events(payload, side, contacts))
    events.sort(
        key=lambda event: (
            int(event["frame_index"]),
            str(event["event_type"]),
            str(event["side"]),
        )
    )
    previous_side: str | None = None
    for event in events:
        if event["event_type"] != "initial_contact":
            continue
        if event["side"] == previous_side:
            event["confidence"] = round(float(event["confidence"]) * 0.85, 6)
            event["alternation_warning"] = True
        previous_side = str(event["side"])
    return events


def detect_contact_events(payload: dict[str, Any]) -> list[dict[str, Any]]:
    """Backward-compatible name for the rear-view event detector."""
    return detect_rear_contact_events(payload)


def stance_pelvic_drop_samples(
    payload: dict[str, Any],
    events: list[dict[str, Any]],
) -> list[dict[str, Any]]:
    """Measure contralateral pelvic drop at each temporal stance midpoint."""
    frames = sorted(
        payload.get("frames", []),
        key=lambda frame: int(frame.get("frame_index", 0)),
    )
    frames_by_index = {
        int(frame.get("frame_index", position)): frame
        for position, frame in enumerate(frames)
    }

    fps = float(payload.get("fps") or 0.0)

    def event_time_ms(
        event: dict[str, Any],
        frame_index: int,
    ) -> float | None:
        if event.get("timestamp_ms") is not None:
            return float(event["timestamp_ms"])
        frame = frames_by_index.get(frame_index)
        return (
            _frame_time_ms(frame, frame_index=frame_index, fps=fps)
            if frame is not None
            else None
        )

    samples: list[dict[str, Any]] = []
    for stance_side in ("left", "right"):
        side_events = sorted(
            (event for event in events if event.get("side") == stance_side),
            key=lambda event: int(event["frame_index"]),
        )
        contact_events = [
            event
            for event in side_events
            if event.get("event_type") == "initial_contact"
        ]
        pairs: list[tuple[dict[str, Any], dict[str, Any]]] = []
        pending_contact: dict[str, Any] | None = None
        invalid_sequence = False
        for candidate in side_events:
            event_type = candidate.get("event_type")
            if event_type == "initial_contact":
                if pending_contact is None and not invalid_sequence:
                    pending_contact = candidate
                else:
                    pending_contact = None
                    invalid_sequence = True
            elif event_type == "toe_off":
                if pending_contact is not None and not invalid_sequence:
                    pairs.append((pending_contact, candidate))
                pending_contact = None
                invalid_sequence = False

        for event, toe_off_event in pairs:
            start = int(event["frame_index"])
            toe_off = int(toe_off_event["frame_index"])
            if toe_off <= start:
                continue

            start_time = event_time_ms(event, start)
            toe_off_time = event_time_ms(toe_off_event, toe_off)
            if (
                start_time is not None
                and toe_off_time is not None
                and toe_off_time <= start_time
            ):
                continue

            contact_position = contact_events.index(event)
            neighbor_contact = None
            if contact_position + 1 < len(contact_events):
                neighbor_contact = contact_events[contact_position + 1]
            elif contact_position > 0:
                neighbor_contact = contact_events[contact_position - 1]
            stride_duration_ms = None
            stance_ratio = None
            if (
                neighbor_contact is not None
                and start_time is not None
                and toe_off_time is not None
            ):
                neighbor_frame = int(neighbor_contact["frame_index"])
                neighbor_time = event_time_ms(neighbor_contact, neighbor_frame)
                if neighbor_time is not None:
                    stride_duration_ms = abs(neighbor_time - start_time)
                if stride_duration_ms and stride_duration_ms > 0.0:
                    minimum_stride_ms = (
                        float(GAIT_CYCLE_SETTINGS["min_duration_seconds"])
                        * 1000.0
                    )
                    maximum_stride_ms = (
                        float(GAIT_CYCLE_SETTINGS["max_duration_seconds"])
                        * 1000.0
                    )
                    stance_ratio = (toe_off_time - start_time) / stride_duration_ms
                    timing_tolerance = 1e-9
                    if not (
                        minimum_stride_ms - timing_tolerance
                        <= stride_duration_ms
                        <= maximum_stride_ms + timing_tolerance
                        and float(CONTACT_SETTINGS["rear_min_stance_ratio"])
                        - timing_tolerance
                        <= stance_ratio
                        <= float(CONTACT_SETTINGS["rear_max_stance_ratio"])
                        + timing_tolerance
                    ):
                        continue

            target_frame = round((start + toe_off) / 2)
            stance_frames = [
                frame
                for frame in frames
                if start <= int(frame.get("frame_index", 0)) <= toe_off
            ]
            if not stance_frames:
                continue
            timing_method = "frame_midpoint_fallback"
            target_time = None
            timed_frames: list[tuple[float, int, dict[str, Any]]] = []
            if start_time is not None and toe_off_time is not None:
                target_time = (start_time + toe_off_time) / 2.0
                for frame in stance_frames:
                    frame_index = int(frame.get("frame_index", 0))
                    current_time = _frame_time_ms(
                        frame,
                        frame_index=frame_index,
                        fps=fps,
                    )
                    if current_time is not None:
                        timed_frames.append((current_time, frame_index, frame))
            if timed_frames and target_time is not None:
                _, frame_index, frame = min(
                    timed_frames,
                    key=lambda item: (
                        abs(item[0] - target_time),
                        abs(item[1] - target_frame),
                    ),
                )
                timing_method = "timestamp_midpoint"
            else:
                frame = min(
                    stance_frames,
                    key=lambda item: abs(
                        int(item.get("frame_index", 0)) - target_frame
                    ),
                )
                frame_index = int(frame.get("frame_index", 0))

            left = _frame_landmark(frame, "left_hip")
            right = _frame_landmark(frame, "right_hip")
            if not _valid_point(left) or not _valid_point(right):
                continue
            assert left is not None and right is not None
            horizontal = abs(float(right["x"]) - float(left["x"]))
            if horizontal <= 0:
                continue
            stance = left if stance_side == "left" else right
            swing = right if stance_side == "left" else left
            drop = math.degrees(
                math.atan2(
                    float(swing["y"]) - float(stance["y"]),
                    horizontal,
                )
            )
            timing_confidence = min(
                float(event.get("confidence", 1.0)),
                float(toe_off_event.get("confidence", 1.0)),
            )
            landmark_confidence = min(
                float(left.get("visibility", 1.0)),
                float(right.get("visibility", 1.0)),
            )
            samples.append(
                {
                    "stance_side": stance_side,
                    "frame_index": frame_index,
                    "start_frame": start,
                    "toe_off_frame": toe_off,
                    "start_timestamp_ms": start_time,
                    "toe_off_timestamp_ms": toe_off_time,
                    "stride_duration_ms": stride_duration_ms,
                    "stance_ratio": stance_ratio,
                    "stance_duration_ms": (
                        toe_off_time - start_time
                        if start_time is not None and toe_off_time is not None
                        else None
                    ),
                    "timing_method": timing_method,
                    "timing_confidence": timing_confidence,
                    "contralateral_drop_deg": drop,
                    "confidence": min(landmark_confidence, timing_confidence),
                }
            )
    return sorted(samples, key=lambda item: int(item["frame_index"]))


def _metric_base(
    *,
    metric_id: str,
    title: str,
    status: str,
    value: float | None,
    unit: str,
    confidence: float,
    warnings: list[str],
    diagnostics: dict[str, Any],
    direction: str | None = None,
    affected_side: str = "none",
    stance_side: str | None = None,
    normal_range: dict[str, Any] | None = None,
    algorithm_version: str = PELVIC_TILT_ALGORITHM_VERSION,
) -> dict[str, Any]:
    return {
        "schema_version": CONTRACT_VERSION,
        "algorithm_version": algorithm_version,
        "threshold_version": THRESHOLD_VERSION,
        "metric_id": metric_id,
        "camera_view": "rear",
        "title": title,
        "status": status,
        "value": value,
        "unit": unit,
        "direction": direction,
        "affected_side": affected_side,
        "stance_side": stance_side,
        "confidence": confidence,
        "normal_range": normal_range,
        "warnings": warnings,
        "diagnostics": diagnostics,
    }


def interpret_pelvic_drop_samples(
    samples: list[dict[str, Any]],
) -> dict[str, Any]:
    """Return the APP contract from stance pelvic-drop samples."""
    values = [float(sample["contralateral_drop_deg"]) for sample in samples]
    side_values = {
        side: [
            float(sample["contralateral_drop_deg"])
            for sample in samples
            if sample.get("stance_side") == side
        ]
        for side in ("left", "right")
    }
    side_medians = {
        side: float(median(selected)) if selected else None
        for side, selected in side_values.items()
    }
    side_counts = {side: len(selected) for side, selected in side_values.items()}
    sufficient = (
        len(values) >= MIN_VALID_STANCE_SAMPLES
        and all(
            count >= MIN_VALID_STANCE_SAMPLES_PER_SIDE
            for count in side_counts.values()
        )
    )
    persistence = (
        sum(value > PELVIC_ATTENTION_DEG for value in values) / len(values)
        if values
        else 0.0
    )
    difference = (
        abs(float(side_medians["left"]) - float(side_medians["right"]))
        if sufficient
        else None
    )
    if not sufficient:
        classification = "insufficient_steps"
        status = "insufficient_data"
    elif (
        float(difference) > PELVIC_SIDE_DIFFERENCE_DEG
        or persistence >= PERSISTENCE_RATIO
    ):
        classification = "screen_attention"
        status = "warning"
    else:
        center = float(median(values))
        if (
            PELVIC_DESCRIPTIVE_REFERENCE_DEG[0]
            <= center
            <= PELVIC_DESCRIPTIVE_REFERENCE_DEG[1]
        ):
            classification = "descriptive_reference"
        elif center < PELVIC_DESCRIPTIVE_REFERENCE_DEG[0]:
            classification = "no_alert_below_reference"
        else:
            classification = "inconsistent_high_review"
        status = "normal"

    direction = None
    affected_side = "none"
    stance_side = None
    if (
        sufficient
        and side_medians["left"] != side_medians["right"]
    ):
        stance_side = (
            "left"
            if float(side_medians["left"]) > float(side_medians["right"])
            else "right"
        )
        affected_side = "right" if stance_side == "left" else "left"
        direction = f"{affected_side}_lower"

    warnings = [
        "Multi-step image-landmark screen; warning means attention, not abnormality or diagnosis."
    ]
    if not sufficient:
        warnings.append(
            f"At least {MIN_VALID_STANCE_SAMPLES} valid stance samples are "
            f"required, including at least "
            f"{MIN_VALID_STANCE_SAMPLES_PER_SIDE} per side "
            f"(left={side_counts['left']}, right={side_counts['right']})."
        )

    stance_durations = [
        float(sample["stance_duration_ms"])
        for sample in samples
        if sample.get("stance_duration_ms") is not None
    ]
    stance_ratios = [
        float(sample["stance_ratio"])
        for sample in samples
        if sample.get("stance_ratio") is not None
    ]
    timing_methods = {
        method: sum(sample.get("timing_method") == method for sample in samples)
        for method in ("timestamp_midpoint", "frame_midpoint_fallback")
    }

    return _metric_base(
        metric_id="pelvic_tilt",
        title="骨盆傾斜",
        status=status,
        value=difference,
        unit="degree",
        confidence=(
            float(_mean(sample.get("confidence", 0.0) for sample in samples) or 0.0)
        ),
        warnings=warnings,
        direction=direction,
        affected_side=affected_side,
        stance_side=stance_side,
        normal_range=(
            {
                "min": 0.0,
                "max": PELVIC_SIDE_DIFFERENCE_DEG,
                "status": "provisional",
            }
            if sufficient
            else None
        ),
        diagnostics={
            "method": "automatic_midstance_contralateral_drop_side_medians",
            "interpretation_version": INTERPRETATION_VERSION,
            "classification": classification,
            "sample_count": len(values),
            "stance_side_sample_counts": side_counts,
            "minimum_required": MIN_VALID_STANCE_SAMPLES,
            "minimum_required_per_side": MIN_VALID_STANCE_SAMPLES_PER_SIDE,
            "mean_stance_duration_ms": (
                float(_mean(stance_durations)) if stance_durations else None
            ),
            "mean_stance_ratio": (
                float(_mean(stance_ratios)) if stance_ratios else None
            ),
            "timing_method_counts": timing_methods,
            "median_contralateral_drop_deg": (
                float(median(values)) if sufficient else None
            ),
            "stance_side_medians_deg": side_medians if sufficient else {},
            "side_difference_warning_deg": PELVIC_SIDE_DIFFERENCE_DEG,
            "persistence_above_attention": persistence if sufficient else None,
            "required_persistence_ratio": PERSISTENCE_RATIO if sufficient else None,
        },
    )


def analyze_rear_pelvic_tilt(
    payload: dict[str, Any],
    *,
    preprocess: bool = True,
) -> dict[str, Any]:
    """Route the pelvic metric through the rear-view contact detector."""
    cleaned = _prepare_payload(payload, preprocess)
    cleaned["view"] = "rear"
    events = detect_rear_contact_events(cleaned)
    samples = stance_pelvic_drop_samples(cleaned, events)
    result = interpret_pelvic_drop_samples(samples)
    result["diagnostics"].update(
        {
            "event_detector_view": REAR_EVENT_DETECTOR_ROUTE,
            "direction_basis": "mediapipe_anatomical_left_right",
        }
    )
    return result


def analyze_pelvic_drop(
    payload: dict[str, Any],
    *,
    preprocess: bool = True,
) -> dict[str, Any]:
    """Backward-compatible name for the rear-view pelvic API."""
    return analyze_rear_pelvic_tilt(payload, preprocess=preprocess)


def _summarize_trunk_series(
    series: list[dict[str, Any]],
) -> dict[str, Any]:
    values = [float(item["value"]) for item in series]
    absolute = [abs(value) for value in values]
    positive = [value for value in values if value > TRUNK_NEUTRAL_BAND]
    negative = [-value for value in values if value < -TRUNK_NEUTRAL_BAND]
    positive_p90 = _percentile(positive, 0.9)
    negative_p90 = _percentile(negative, 0.9)
    strongest = max(positive_p90 or 0.0, negative_p90 or 0.0)
    imbalance = (
        abs((positive_p90 or 0.0) - (negative_p90 or 0.0)) / strongest
        if strongest
        else None
    )
    if strongest <= TRUNK_NEUTRAL_BAND:
        balance = "neutral"
    elif imbalance is not None and imbalance < 0.3:
        balance = "balanced"
    elif (positive_p90 or 0.0) > (negative_p90 or 0.0):
        balance = "positive_dominant"
    else:
        balance = "negative_dominant"

    segment_length = max(1, len(values) // 3)
    early = _percentile((abs(value) for value in values[:segment_length]), 0.9) or 0.0
    late = _percentile((abs(value) for value in values[-segment_length:]), 0.9) or 0.0
    relative_change = (late - early) / max(early, TRUNK_NEUTRAL_BAND)
    if late - early > TRUNK_NEUTRAL_BAND and relative_change >= 0.25:
        trend = "increasing"
    elif late - early < -TRUNK_NEUTRAL_BAND and relative_change <= -0.25:
        trend = "decreasing"
    else:
        trend = "stable"
    return {
        "p90_abs_rotation_proxy": _percentile(absolute, 0.9),
        "max_abs_excursion": max(absolute),
        "warning_excursion_ratio": (
            sum(value >= TRUNK_WARNING for value in absolute) / len(absolute)
        ),
        "pattern_balance": balance,
        "trend": trend,
    }


def analyze_trunk_rotation(
    payload: dict[str, Any],
    *,
    preprocess: bool = True,
) -> dict[str, Any]:
    """Compute the shoulder–opposite-hip 2D asymmetry score."""
    cleaned = _prepare_payload(payload, preprocess)
    frames = cleaned.get("frames", [])
    series = []
    for position, frame in enumerate(frames):
        left_shoulder = _frame_landmark(frame, "left_shoulder")
        right_shoulder = _frame_landmark(frame, "right_shoulder")
        left_hip = _frame_landmark(frame, "left_hip")
        right_hip = _frame_landmark(frame, "right_hip")
        diagonal_1 = _distance_2d(left_shoulder, right_hip)
        diagonal_2 = _distance_2d(right_shoulder, left_hip)
        if (
            diagonal_1 is None
            or diagonal_2 is None
            or diagonal_1 + diagonal_2 == 0
        ):
            continue
        points = (left_shoulder, right_shoulder, left_hip, right_hip)
        score = (diagonal_1 - diagonal_2) / (diagonal_1 + diagonal_2)
        timestamp = _frame_time_ms(frame)
        series.append(
            {
                "frame_index": int(frame.get("frame_index", position)),
                "timestamp_ms": 0.0 if timestamp is None else timestamp,
                "value": score,
                "quality": min(
                    float(point.get("visibility", 1.0))
                    for point in points
                    if point is not None
                ),
            }
        )

    valid_ratio = len(series) / len(frames) if frames else 0.0
    diagnostics: dict[str, Any] = {
        "method": "diagonal_asymmetry_2d_proxy",
        "valid_frame_ratio": valid_ratio,
        "minimum_valid_frame_ratio": MIN_VALID_FRAME_RATIO,
        "three_d_policy": "research_only_not_in_app_result",
    }
    if valid_ratio < MIN_VALID_FRAME_RATIO or not series:
        return _metric_base(
            metric_id="trunk_rotation",
            title="軀幹旋轉",
            status="insufficient_data",
            value=None,
            unit="normalized_score",
            confidence=0.0,
            warnings=[
                "At least 85% of frames need all four visible shoulder and hip landmarks."
            ],
            diagnostics=diagnostics,
            normal_range=None,
            algorithm_version=TRUNK_ROTATION_ALGORITHM_VERSION,
        )

    mean_abs = float(_mean(abs(item["value"]) for item in series) or 0.0)
    if mean_abs >= TRUNK_CRITICAL:
        status = "critical"
    elif mean_abs >= TRUNK_WARNING:
        status = "warning"
    else:
        status = "normal"
    peak = max(series, key=lambda item: abs(float(item["value"])))
    diagnostics.update(_summarize_trunk_series(series))
    diagnostics["peak_frame"] = peak["frame_index"]
    return _metric_base(
        metric_id="trunk_rotation",
        title="軀幹旋轉",
        status=status,
        value=mean_abs,
        unit="normalized_score",
        direction=None,
        confidence=float(_mean(item["quality"] for item in series) or 0.0)
        * valid_ratio,
        warnings=[
            "Uncalibrated 2D asymmetry proxy; positive and negative patterns are not anatomical rotation directions.",
            "Clip-level left or right rotation is not interpreted.",
        ],
        diagnostics=diagnostics,
        normal_range={
            "min": 0.0,
            "max": TRUNK_WARNING,
            "status": "provisional",
        },
        algorithm_version=TRUNK_ROTATION_ALGORITHM_VERSION,
    )


def analyze_posterior_landmarks(
    payload: dict[str, Any],
    *,
    preprocess: bool = True,
) -> dict[str, Any]:
    """Return the public demo metric envelope for rear-view landmarks."""
    metrics = {
        "骨盆傾斜": analyze_rear_pelvic_tilt(
            payload,
            preprocess=preprocess,
        ),
        "軀幹旋轉": analyze_trunk_rotation(
            payload,
            preprocess=preprocess,
        ),
    }
    return {
        "schema_version": CONTRACT_VERSION,
        "algorithm_version": POSTERIOR_ENVELOPE_VERSION,
        "threshold_version": THRESHOLD_VERSION,
        "metrics": metrics,
        "form_score": calculate_posterior_view_form_score(metrics),
    }
