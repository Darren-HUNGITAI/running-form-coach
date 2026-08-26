"""Periodic, motion-based treadmill stance detection."""

from __future__ import annotations

from bisect import bisect_right
from dataclasses import dataclass
from math import sqrt
from statistics import median
from typing import Any

from running_metrics.config import MIN_VISIBILITY
from running_metrics.gait.foot_signals import visible_body_height
from running_metrics.landmark_schema import frame_landmark

MIN_STRIDE_SECONDS = 0.35
MAX_STRIDE_SECONDS = 1.20
STARTUP_SECONDS = 0.16


@dataclass(frozen=True)
class ContactCandidate:
    """A possible initial contact supported by local foot motion."""

    frame: int
    score: float


def _percentile(values: list[float], q: float) -> float:
    if not values:
        return 0.0
    ordered = sorted(values)
    index = min(max(round((len(ordered) - 1) * q), 0), len(ordered) - 1)
    return ordered[index]


def _valid_point(frame: dict[str, Any], name: str) -> dict[str, Any] | None:
    point = frame_landmark(frame, name)
    if point is None or float(point.get("visibility", 1.0)) < MIN_VISIBILITY:
        return None
    return point if "x" in point and "y" in point else None


def build_foot_motion(payload: dict[str, Any], side: str) -> list[dict[str, float | int | bool | None]]:
    """Build a visibility-filtered ankle/heel/toe motion signal."""
    body_height = visible_body_height(payload)
    signal: list[dict[str, float | int | bool | None]] = []
    for frame_index, frame in enumerate(payload.get("frames", [])):
        ankle = _valid_point(frame, f"{side}_ankle")
        heel = _valid_point(frame, f"{side}_heel")
        toe = _valid_point(frame, f"{side}_foot_index")
        points = [point for point in (ankle, heel, toe) if point is not None]
        contact_points = [point for point in (heel, toe) if point is not None]
        if not points or not contact_points:
            signal.append(
                {
                    "frame": frame_index,
                    "valid": False,
                    "x": None,
                    "y": None,
                    "vx": None,
                    "vy": None,
                    "visibility": 0.0,
                }
            )
            continue

        x_values = sorted(float(point["x"]) for point in points)
        signal.append(
            {
                "frame": frame_index,
                "valid": True,
                "x": median(x_values),
                "y": max(float(point["y"]) for point in contact_points),
                "vx": None,
                "vy": None,
                "visibility": median(float(point.get("visibility", 1.0)) for point in points),
            }
        )

    for frame_index in range(1, len(signal)):
        current = signal[frame_index]
        previous = signal[frame_index - 1]
        if current["valid"] and previous["valid"]:
            current["vx"] = (float(current["x"]) - float(previous["x"])) / body_height
            current["vy"] = (float(current["y"]) - float(previous["y"])) / body_height
    return signal


def _correlation(left: list[float], right: list[float]) -> float:
    if len(left) != len(right) or len(left) < 3:
        return 0.0
    left_mean = sum(left) / len(left)
    right_mean = sum(right) / len(right)
    left_centered = [value - left_mean for value in left]
    right_centered = [value - right_mean for value in right]
    denominator = sqrt(
        sum(value * value for value in left_centered) * sum(value * value for value in right_centered)
    )
    if denominator <= 1e-12:
        return 0.0
    return sum(a * b for a, b in zip(left_centered, right_centered)) / denominator


def estimate_stride_period(signal: list[dict[str, float | int | bool | None]], fps: float) -> int:
    """Estimate same-leg stride duration from foot-trajectory autocorrelation."""
    minimum_lag = max(4, round(MIN_STRIDE_SECONDS * fps))
    maximum_lag = min(maximum_possible := max(minimum_lag, len(signal) // 3), round(MAX_STRIDE_SECONDS * fps))
    best_lag = minimum_lag
    best_correlation = float("-inf")

    for lag in range(minimum_lag, maximum_lag + 1):
        current_values: list[float] = []
        lagged_values: list[float] = []
        for frame_index in range(lag, len(signal)):
            current = signal[frame_index].get("x")
            lagged = signal[frame_index - lag].get("x")
            if current is None or lagged is None:
                continue
            current_values.append(float(current))
            lagged_values.append(float(lagged))
        if len(current_values) < max(12, lag):
            continue
        correlation = _correlation(current_values, lagged_values)
        if correlation > best_correlation:
            best_correlation = correlation
            best_lag = lag

    return min(best_lag, maximum_possible)


def estimate_backward_sign(signal: list[dict[str, float | int | bool | None]]) -> int:
    """Return the horizontal sign associated with belt-supported foot motion."""
    y_values = [float(item["y"]) for item in signal if item.get("y") is not None]
    low_threshold = _percentile(y_values, 0.65)
    low_foot_velocities = [
        float(item["vx"])
        for item in signal
        if item.get("y") is not None
        and float(item["y"]) >= low_threshold
        and item.get("vx") is not None
    ]
    return 1 if low_foot_velocities and median(low_foot_velocities) > 0 else -1


def _rank_function(signal: list[dict[str, float | int | bool | None]]):
    ordered = sorted(float(item["y"]) for item in signal if item.get("y") is not None)

    def rank(value: float) -> float:
        return bisect_right(ordered, value) / len(ordered) if ordered else 0.0

    return rank


def _highest_scoring_cluster_candidates(
    raw: list[ContactCandidate],
) -> list[ContactCandidate]:
    """Collapse adjacent candidate frames to the highest-scoring actual frame."""
    clusters: list[list[ContactCandidate]] = []
    for candidate in raw:
        if clusters and candidate.frame <= clusters[-1][-1].frame + 1:
            clusters[-1].append(candidate)
        else:
            clusters.append([candidate])
    return [
        max(cluster, key=lambda item: (item.score, -item.frame))
        for cluster in clusters
    ]


def contact_candidates(
    signal: list[dict[str, float | int | bool | None]],
    stride_period: int,
    backward_sign: int,
    fps: float,
) -> list[ContactCandidate]:
    """Find swing-to-backward-support transitions with prior airborne evidence."""
    y_rank = _rank_function(signal)
    startup_frames = max(3, round(STARTUP_SECONDS * fps))
    lookback_frames = max(5, round(0.55 * stride_period))
    descent_frames = max(3, round(0.30 * stride_period))
    raw: list[ContactCandidate] = []

    for frame_index in range(startup_frames, len(signal) - 4):
        current = signal[frame_index]
        if not current.get("valid") or current.get("vx") is None or current.get("y") is None:
            continue

        past = [
            signal[index]
            for index in range(max(1, frame_index - lookback_frames), frame_index)
            if signal[index].get("valid")
        ]
        recent = past[-3:]
        future = [signal[index] for index in range(frame_index, frame_index + 4) if signal[index].get("valid")]
        if len(past) < 3 or len(recent) < 2 or len(future) < 3:
            continue

        past_backward = [
            backward_sign * float(item["vx"]) for item in past if item.get("vx") is not None
        ]
        recent_backward = [
            backward_sign * float(item["vx"]) for item in recent if item.get("vx") is not None
        ]
        future_backward = [
            backward_sign * float(item["vx"]) for item in future if item.get("vx") is not None
        ]
        recent_vertical = [
            float(item["vy"])
            for item in past[-descent_frames:]
            if item.get("vy") is not None
        ]
        if not past_backward or not recent_backward or len(future_backward) < 3 or not recent_vertical:
            continue

        current_backward = backward_sign * float(current["vx"])
        airborne_frames = sum(
            y_rank(float(item["y"])) < 0.55 for item in past if item.get("y") is not None
        )
        forward_frames = sum(value < -0.004 for value in past_backward)
        backward_persistence = sum(value >= 0.004 for value in future_backward)
        was_forward_or_stationary = min(recent_backward) < 0.004
        was_descending = max(recent_vertical) > 0.002
        low_enough = y_rank(float(current["y"])) >= 0.55

        if not (
            airborne_frames >= 2
            and forward_frames >= 2
            and was_descending
            and low_enough
            and current_backward >= 0.006
            and backward_persistence >= 3
            and was_forward_or_stationary
        ):
            continue

        transition_strength = median(future_backward) - median(recent_backward)
        score = (
            1.5 * min(max(transition_strength / 0.05, 0.0), 2.0)
            + y_rank(float(current["y"]))
            + backward_persistence / 4.0
            + min(max(max(recent_vertical) / 0.02, 0.0), 1.0)
            + float(current.get("visibility") or 0.0)
        )
        raw.append(ContactCandidate(frame=frame_index, score=score))

    return _highest_scoring_cluster_candidates(raw)


def select_periodic_contacts(
    candidates: list[ContactCandidate],
    stride_period: int,
) -> list[int]:
    """Select the longest high-quality candidate chain near the estimated stride period."""
    if not candidates:
        return []
    minimum_interval = 0.65 * stride_period
    maximum_interval = 2.35 * stride_period
    scores: list[tuple[int, float, float]] = []
    previous_indexes: list[int | None] = []

    def chain_key(score: tuple[int, float, float]) -> tuple[int, float, float]:
        count, quality, regularity = score
        return count, quality + regularity, quality

    for index, candidate in enumerate(candidates):
        best = (1, candidate.score, 0.0)
        best_previous: int | None = None
        for previous_index in range(index):
            interval = candidate.frame - candidates[previous_index].frame
            if interval < minimum_interval or interval > maximum_interval:
                continue
            stride_count = round(interval / stride_period)
            if stride_count not in {1, 2}:
                continue
            count, quality, regularity = scores[previous_index]
            option = (
                count + 1,
                quality + candidate.score,
                regularity
                - abs(interval - stride_count * stride_period) / stride_period
                - 0.35 * (stride_count - 1),
            )
            if chain_key(option) > chain_key(best):
                best = option
                best_previous = previous_index
        scores.append(best)
        previous_indexes.append(best_previous)

    best_index = max(
        range(len(candidates)),
        key=lambda index: (*chain_key(scores[index]), candidates[index].frame),
    )
    selected: list[int] = []
    while best_index is not None:
        selected.append(candidates[best_index].frame)
        best_index = previous_indexes[best_index]
    return list(reversed(selected))


def detect_initial_contacts(
    payload: dict[str, Any],
    side: str,
) -> tuple[list[int], int]:
    """Detect a periodic sequence of same-leg initial contacts."""
    signal = build_foot_motion(payload, side)
    fps = float(payload.get("fps") or 30.0)
    stride_period = estimate_stride_period(signal, fps)
    backward_sign = estimate_backward_sign(signal)
    candidates = contact_candidates(signal, stride_period, backward_sign, fps)
    contacts = select_periodic_contacts(candidates, stride_period)
    return contacts, stride_period


def _mean_period_error(contacts: list[int], stride_period: int) -> float:
    if len(contacts) < 2:
        return float("inf")
    return sum(
        abs((contacts[index + 1] - contacts[index]) - stride_period)
        for index in range(len(contacts) - 1)
    ) / (len(contacts) - 1)


def detect_bilateral_initial_contacts(payload: dict[str, Any]) -> dict[str, tuple[list[int], int]]:
    """Detect both legs independently without relaxed or synthetic fallback events."""
    fps = float(payload.get("fps") or 30.0)
    independent: dict[str, tuple[list[int], int]] = {}
    for side in ("left", "right"):
        signal = build_foot_motion(payload, side)
        stride_period = estimate_stride_period(signal, fps)
        backward_sign = estimate_backward_sign(signal)
        candidates = contact_candidates(signal, stride_period, backward_sign, fps)
        contacts = select_periodic_contacts(candidates, stride_period)
        independent[side] = (contacts, stride_period)
    return independent


def _raw_toe_offs_for_contacts(
    payload: dict[str, Any],
    side: str,
    initial_contacts: list[int],
    stride_period: int | None = None,
) -> list[int]:
    """Find the final support frame before sustained vertical foot ascent."""
    if not initial_contacts:
        return []
    signal = build_foot_motion(payload, side)
    fps = float(payload.get("fps") or 30.0)
    period = stride_period or estimate_stride_period(signal, fps)
    backward_sign = estimate_backward_sign(signal)
    body_height = visible_body_height(payload)
    toe_offs: list[int] = []

    for contact_index, initial_contact in enumerate(initial_contacts):
        next_contact = (
            initial_contacts[contact_index + 1]
            if contact_index + 1 < len(initial_contacts)
            else len(signal) - 1
        )
        search_start = initial_contact + max(2, round(0.15 * period))
        search_end = min(
            len(signal) - 4,
            next_contact - 3,
            initial_contact + round(0.55 * period),
        )
        scored: list[tuple[float, int]] = []
        for boundary_probe in range(search_start, search_end + 1):
            previous_y = [
                float(signal[index]["y"])
                for index in range(boundary_probe - 2, boundary_probe + 1)
                if signal[index].get("y") is not None
            ]
            future_y = [
                float(signal[index]["y"])
                for index in range(boundary_probe + 1, boundary_probe + 4)
                if signal[index].get("y") is not None
            ]
            future_vy = [
                float(signal[index]["vy"])
                for index in range(boundary_probe + 1, boundary_probe + 4)
                if signal[index].get("vy") is not None
            ]
            previous_backward = [
                backward_sign * float(signal[index]["vx"])
                for index in range(boundary_probe - 2, boundary_probe + 1)
                if signal[index].get("vx") is not None
            ]
            if len(previous_y) < 2 or len(future_y) < 2 or len(future_vy) < 2:
                continue
            rise = (median(previous_y) - median(future_y)) / body_height
            ascent_velocity = -median(future_vy)
            prior_support = max(0.0, median(previous_backward)) if previous_backward else 0.0
            scored.append((2.0 * rise + ascent_velocity + 0.2 * prior_support, boundary_probe))

        if not scored:
            is_short_single_cycle = len(initial_contacts) == 1 and len(signal) <= round(1.5 * period)
            fallback_toe_off = min(
                len(signal) - 1,
                initial_contact + max(1, round(0.25 * period)),
            )
            toe_offs.append(fallback_toe_off if is_short_single_cycle else initial_contact)
            continue
        strongest_probe = max(scored)[1]
        toe_offs.append(max(initial_contact, strongest_probe - 2))
    return toe_offs


def _median_plausible_duration(
    contacts: list[int],
    toe_offs: list[int],
    stride_period: int,
) -> float | None:
    minimum_duration = max(2, round(0.12 * stride_period))
    maximum_duration = max(minimum_duration, round(0.55 * stride_period))
    durations = [
        toe_off - contact
        for contact, toe_off in zip(contacts, toe_offs)
        if minimum_duration <= toe_off - contact <= maximum_duration
    ]
    return median(durations) if durations else None


def _shared_stance_duration(payload: dict[str, Any]) -> int | None:
    bilateral = detect_bilateral_initial_contacts(payload)
    side_durations: list[float] = []
    for side in ("left", "right"):
        contacts, stride_period = bilateral[side]
        toe_offs = _raw_toe_offs_for_contacts(payload, side, contacts, stride_period)
        duration = _median_plausible_duration(contacts, toe_offs, stride_period)
        if duration is not None:
            side_durations.append(duration)
    if not side_durations:
        return None
    return int(median(side_durations) + 0.5)


def detect_toe_offs_for_contacts(
    payload: dict[str, Any],
    side: str,
    initial_contacts: list[int],
    stride_period: int | None = None,
) -> list[int]:
    """Detect toe-off and suppress phase-duration outliers with bilateral timing."""
    signal_length = len(payload.get("frames", []))
    signal = build_foot_motion(payload, side)
    fps = float(payload.get("fps") or 30.0)
    period = stride_period or estimate_stride_period(signal, fps)
    raw_toe_offs = _raw_toe_offs_for_contacts(payload, side, initial_contacts, period)
    shared_duration = _shared_stance_duration(payload)
    if shared_duration is None:
        return raw_toe_offs

    stabilized: list[int] = []
    for contact, raw_toe_off in zip(initial_contacts, raw_toe_offs):
        if contact + shared_duration + 2 >= signal_length:
            stabilized.append(contact)
            continue
        raw_duration = raw_toe_off - contact
        if raw_duration > 0 and abs(raw_duration - shared_duration) > 1:
            stabilized_duration = (
                shared_duration
                if raw_duration == 1
                else (raw_duration + shared_duration + 1) // 2
            )
            stabilized_toe_off = min(contact + stabilized_duration, signal_length - 1)
            stabilized.append(contact if stabilized_toe_off >= signal_length - 1 else stabilized_toe_off)
        else:
            stabilized.append(raw_toe_off)
    return stabilized
