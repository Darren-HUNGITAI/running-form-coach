"""Cadence metric for side-view landmark JSON."""

from __future__ import annotations

from statistics import median, pstdev
from typing import Any

from running_metrics.config import (
    CADENCE_DUPLICATE_INTERVAL_SEC,
    CADENCE_DUPLICATE_REVIEW_SPM,
    CADENCE_LOW_SPM,
    CADENCE_MODERATE_SPM,
    CADENCE_STRICT_DUPLICATE_INTERVAL_SEC,
    CADENCE_STRICT_DUPLICATE_REVIEW_SPM,
    MIN_VISIBILITY,
    MVP_WARNING,
)
from running_metrics.geometry import safe_mean
from running_metrics.gait.foot_signals import visible_body_height
from running_metrics.gait.stance_detection import detect_initial_contacts
from running_metrics.landmark_schema import frame_landmark, timestamp_ms
from running_metrics.report import insufficient_metric, quality_for_frames
from running_metrics.side_view import select_near_leg

MISSING_CONTACT_INTERVAL_RATIO = 1.7
PARTIAL_VISIBILITY = 0.1
MIN_STRIDE_INTERVAL_SEC = 0.35
CADENCE_LOW_CONFIDENCE = 0.45
CADENCE_REVIEW_CONFIDENCE = 0.60
CADENCE_MAX_RELIABLE_INTERVAL_CV = 0.35
MAX_MISSING_CONTACT_REPAIRS = 8


def _classify_cadence(value: float) -> str:
    if value >= CADENCE_LOW_SPM:
        return "low"
    if value >= CADENCE_MODERATE_SPM:
        return "moderate"
    return "high"


def _frame_time_sec(payload: dict[str, Any], frame_index: int) -> float:
    frame = payload["frames"][frame_index]
    if "timestamp_ms" in frame or "timestamp_sec" in frame:
        return timestamp_ms(frame) / 1000.0
    fps = float(payload.get("fps") or 0.0)
    return frame_index / fps if fps else 0.0


def _cadence_from_frames(payload: dict[str, Any], strike_frames: list[int]) -> dict[str, Any] | None:
    times = [_frame_time_sec(payload, frame_index) for frame_index in strike_frames]
    intervals = [end - start for start, end in zip(times, times[1:]) if end > start]
    mean_interval = safe_mean(intervals)
    if not mean_interval or len(times) < 2:
        return None
    contact_span = times[-1] - times[0]
    complete_stride_count = len(strike_frames) - 1
    if contact_span <= 0 or complete_stride_count <= 0:
        return None
    return {
        "cadence": 120.0 * complete_stride_count / contact_span,
        "mean_interval": mean_interval,
        "contact_span": contact_span,
        "complete_stride_count": complete_stride_count,
        "stride_intervals": intervals,
        "instantaneous_cadences": [120.0 / interval for interval in intervals],
    }


def _interval_variability(intervals: list[float]) -> float | None:
    if len(intervals) < 2:
        return None
    mean_interval = safe_mean(intervals)
    if not mean_interval:
        return None
    return pstdev(intervals) / mean_interval


def _median_relative_interval_error(intervals: list[float]) -> float | None:
    if len(intervals) < 2:
        return None
    typical_interval = median(intervals)
    if typical_interval <= 0:
        return None
    return median([abs(interval - typical_interval) / typical_interval for interval in intervals])


def _landmark_if_tracked(frame: dict[str, Any], name: str) -> dict[str, Any] | None:
    point = frame_landmark(frame, name)
    if point is None or "x" not in point or "y" not in point:
        return None
    return point if float(point.get("visibility", 1.0)) >= PARTIAL_VISIBILITY else None


def _weak_motion_signal(payload: dict[str, Any], side: str) -> list[dict[str, Any]]:
    body_height = visible_body_height(payload)
    signal: list[dict[str, Any]] = []
    for frame_index, frame in enumerate(payload.get("frames", [])):
        points = [
            _landmark_if_tracked(frame, f"{side}_ankle"),
            _landmark_if_tracked(frame, f"{side}_heel"),
            _landmark_if_tracked(frame, f"{side}_foot_index"),
        ]
        visible = [point for point in points if point is not None]
        foot_points = [point for point in points[1:] if point is not None]
        if not visible or not foot_points:
            signal.append({"frame": frame_index, "valid": False, "x": None, "y": None, "visibility": 0.0, "vx": None, "vy": None, "ay": None})
            continue
        signal.append(
            {
                "frame": frame_index,
                "valid": True,
                "x": sum(float(point["x"]) for point in visible) / len(visible),
                "y": max(float(point["y"]) for point in foot_points),
                "visibility": max(float(point.get("visibility", 1.0)) for point in foot_points),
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


def _contact_visibility(payload: dict[str, Any], side: str, frame_index: int) -> float:
    frame = payload["frames"][frame_index]
    points = [
        frame_landmark(frame, f"{side}_ankle"),
        frame_landmark(frame, f"{side}_heel"),
        frame_landmark(frame, f"{side}_foot_index"),
    ]
    visible = [float(point.get("visibility", 1.0)) for point in points if point is not None]
    return max(visible) if visible else 0.0


def _estimate_backward_sign(signal: list[dict[str, Any]]) -> int:
    values = [float(item["y"]) for item in signal if item.get("valid") and item.get("y") is not None]
    if not values:
        return -1
    low_region = sorted(values)[int((len(values) - 1) * 0.65)]
    stance_vx = [
        float(item["vx"])
        for item in signal
        if item.get("valid") and item.get("vx") is not None and item.get("y") is not None and float(item["y"]) >= low_region
    ]
    if not stance_vx:
        return -1
    return 1 if median(stance_vx) > 0 else -1


def _stance_confirmation_score(signal: list[dict[str, Any]], frames: list[int]) -> float:
    if not frames:
        return 0.0
    backward_sign = _estimate_backward_sign(signal)
    scores: list[float] = []
    for frame in frames:
        if frame < 0 or frame >= len(signal):
            scores.append(0.0)
            continue
        item = signal[frame]
        if not item.get("valid") or item.get("y") is None:
            scores.append(0.0)
            continue
        future = [
            sample
            for sample in signal[frame + 1 : min(len(signal), frame + 5)]
            if sample.get("valid") and sample.get("y") is not None
        ]
        if len(future) < 2:
            scores.append(0.25)
            continue
        future_vx = [float(sample["vx"]) for sample in future if sample.get("vx") is not None]
        backward_ratio = (
            sum(1 for vx in future_vx if backward_sign * vx > 0.003) / len(future_vx)
            if future_vx
            else 0.0
        )
        y_values = [float(item["y"])] + [float(sample["y"]) for sample in future]
        stable_height = 1.0 if max(y_values) - min(y_values) <= 0.06 else 0.0
        visibility = min(max(float(item.get("visibility", 0.0)), 0.0), 1.0)
        scores.append((backward_ratio + stable_height + visibility) / 3.0)
    return safe_mean(scores) or 0.0


def _estimated_contact_in_interval(payload: dict[str, Any], side: str, start_frame: int, end_frame: int) -> int | None:
    signal = _weak_motion_signal(payload, side)
    backward_sign = _estimate_backward_sign(signal)
    window = [
        item
        for item in signal[start_frame + 1 : end_frame]
        if item.get("valid") and item.get("y") is not None and item.get("visibility", 0.0) >= PARTIAL_VISIBILITY
    ]
    if len(window) < 3:
        return None
    lowest_y = max(float(item["y"]) for item in window)
    scored: list[tuple[float, int]] = []
    for item in window:
        frame = int(item["frame"])
        future = [
            sample
            for sample in signal[frame + 1 : min(len(signal), frame + 5)]
            if sample.get("valid") and sample.get("vx") is not None and sample.get("y") is not None
        ]
        previous = signal[frame - 1] if frame > 0 else None
        score = 0.0
        if float(item["y"]) >= lowest_y - 0.025:
            score += 2.0
        if item.get("ay") is not None and float(item["ay"]) < -0.006:
            score += 1.0
        if previous and previous.get("vy") is not None and float(previous["vy"]) > 0.008:
            score += 1.0
        if future and sum(1 for sample in future if backward_sign * float(sample["vx"]) > 0.003) >= 1:
            score += 1.0
        if future:
            y_values = [float(sample["y"]) for sample in future] + [float(item["y"])]
            if max(y_values) - min(y_values) <= 0.06:
                score += 1.0
        if score >= 3.0:
            scored.append((score, frame))
    if not scored:
        return None
    return max(scored, key=lambda pair: (pair[0], -abs(pair[1] - ((start_frame + end_frame) // 2))))[1]


def _repair_missing_contacts(payload: dict[str, Any], side: str, frames: list[int]) -> tuple[list[int], list[int], list[dict[str, Any]]]:
    """Insert weakly estimated contacts in long intervals and mark untrusted intervals."""
    repaired = sorted(frames)
    estimated: list[int] = []
    for _ in range(MAX_MISSING_CONTACT_REPAIRS):
        times = [_frame_time_sec(payload, frame) for frame in repaired]
        intervals = [end - start for start, end in zip(times, times[1:]) if end > start]
        if len(intervals) < 2:
            break
        normal_stride = _normal_stride_interval(intervals)
        if not normal_stride:
            break
        inserted = False
        for start_frame, end_frame, interval in zip(repaired, repaired[1:], intervals):
            if interval <= MISSING_CONTACT_INTERVAL_RATIO * normal_stride:
                continue
            candidate = _estimated_contact_in_interval(payload, side, start_frame, end_frame)
            midpoint = (start_frame + end_frame) / 2.0
            min_distance_from_endpoint = (end_frame - start_frame) * 0.25
            candidate_is_central = (
                candidate is not None
                and abs(candidate - midpoint) <= (end_frame - start_frame) * 0.30
                and candidate - start_frame >= min_distance_from_endpoint
                and end_frame - candidate >= min_distance_from_endpoint
            )
            if candidate is None or candidate in repaired or not candidate_is_central:
                continue
            repaired.append(candidate)
            estimated.append(candidate)
            repaired.sort()
            inserted = True
            break
        if not inserted:
            break

    rejected_intervals: list[dict[str, Any]] = []
    times = [_frame_time_sec(payload, frame) for frame in repaired]
    intervals = [end - start for start, end in zip(times, times[1:]) if end > start]
    normal_stride = _normal_stride_interval(intervals)
    if normal_stride:
        for start_frame, end_frame, interval in zip(repaired, repaired[1:], intervals):
            if interval > MISSING_CONTACT_INTERVAL_RATIO * normal_stride:
                rejected_intervals.append(
                    {
                        "start_frame": start_frame,
                        "end_frame": end_frame,
                        "interval_sec": interval,
                        "reason": "long_stride_interval_without_weak_contact_evidence",
                    }
                )
    return repaired, sorted(estimated), rejected_intervals


def _cadence_from_usable_intervals(
    payload: dict[str, Any],
    strike_frames: list[int],
    rejected_intervals: list[dict[str, Any]],
) -> dict[str, Any] | None:
    rejected_pairs = {(int(item["start_frame"]), int(item["end_frame"])) for item in rejected_intervals}
    times = [_frame_time_sec(payload, frame) for frame in strike_frames]
    usable_intervals: list[float] = []
    runs: list[dict[str, Any]] = []
    current_run = [strike_frames[0]] if strike_frames else []
    for start_frame, end_frame, start_time, end_time in zip(strike_frames, strike_frames[1:], times, times[1:]):
        if end_time <= start_time:
            continue
        if (start_frame, end_frame) in rejected_pairs:
            if len(current_run) >= 2:
                runs.append({"frames": current_run, "stride_count": len(current_run) - 1})
            current_run = [end_frame]
            continue
        usable_intervals.append(end_time - start_time)
        current_run.append(end_frame)
    if len(current_run) >= 2:
        runs.append({"frames": current_run, "stride_count": len(current_run) - 1})
    if not usable_intervals:
        return None
    observed_span = sum(usable_intervals)
    complete_stride_count = len(usable_intervals)
    return {
        "cadence": 120.0 * complete_stride_count / observed_span,
        "mean_interval": safe_mean(usable_intervals),
        "contact_span": observed_span,
        "complete_stride_count": complete_stride_count,
        "stride_intervals": usable_intervals,
        "instantaneous_cadences": [120.0 / interval for interval in usable_intervals],
        "uninterrupted_contact_runs": runs,
        "rejected_intervals": rejected_intervals,
    }


def _deduplicate_short_intervals(
    payload: dict[str, Any],
    strike_frames: list[int],
    min_interval_sec: float,
) -> list[int]:
    deduped: list[int] = []
    for frame_index in strike_frames:
        if not deduped:
            deduped.append(frame_index)
            continue
        interval = _frame_time_sec(payload, frame_index) - _frame_time_sec(payload, deduped[-1])
        if interval >= min_interval_sec:
            deduped.append(frame_index)
    return deduped


def _normal_stride_interval(intervals: list[float]) -> float | None:
    """Estimate normal stride time without letting long missing-contact gaps dominate."""
    usable = [interval for interval in intervals if interval >= MIN_STRIDE_INTERVAL_SEC]
    if not usable:
        return None
    ordered = sorted(usable)
    if len(ordered) <= 2:
        return ordered[0]
    lower_half = ordered[: max(1, len(ordered) // 2)]
    return median(lower_half)


def _cadence_sequence_quality(
    payload: dict[str, Any],
    side: str,
    strike_frames: list[int],
    estimated_frames: list[int],
    cadence_stats: dict[str, Any] | None,
) -> dict[str, Any]:
    signal = _weak_motion_signal(payload, side)
    low_visibility_frames = [
        frame for frame in strike_frames
        if _contact_visibility(payload, side, frame) < MIN_VISIBILITY
    ]
    intervals = cadence_stats.get("stride_intervals", []) if cadence_stats else []
    interval_cv = _interval_variability(intervals)
    relative_error = _median_relative_interval_error(intervals)
    periodicity_score = 1.0 if relative_error is None else max(0.0, 1.0 - relative_error * 3.0)
    stance_score = _stance_confirmation_score(signal, strike_frames)
    valid_contact_count = len([frame for frame in strike_frames if frame not in set(estimated_frames)])
    rejected_count = len(cadence_stats.get("rejected_intervals", [])) if cadence_stats else 0
    complete_stride_count = int(cadence_stats.get("complete_stride_count", 0)) if cadence_stats else 0
    low_visibility_ratio = len(low_visibility_frames) / len(strike_frames) if strike_frames else 1.0
    estimated_contact_ratio = len(estimated_frames) / len(strike_frames) if strike_frames else 0.0
    rejected_ratio = rejected_count / max(complete_stride_count + rejected_count, 1)

    confidence = (
        0.25 * min(valid_contact_count / 4.0, 1.0)
        + 0.25 * periodicity_score
        + 0.25 * stance_score
        + 0.15 * (1.0 - low_visibility_ratio)
        + 0.10 * (1.0 - rejected_ratio)
    )
    confidence *= 1.0 - 0.5 * estimated_contact_ratio
    if estimated_contact_ratio >= 0.4:
        confidence = min(confidence, 0.59)
    if complete_stride_count < 2:
        confidence = min(confidence, 0.45)
    elif complete_stride_count < 3:
        confidence = min(confidence, 0.65)

    selection_score = (
        valid_contact_count * 4.0
        + complete_stride_count * 3.0
        + periodicity_score * 4.0
        + stance_score * 5.0
        - (interval_cv or 0.0) * 3.0
        - len(low_visibility_frames) * 2.0
        - len(estimated_frames) * 0.5
        - rejected_count * 3.0
    )
    if cadence_stats is None:
        selection_score -= 100.0

    return {
        "valid_contact_count": valid_contact_count,
        "estimated_contact_count": len(estimated_frames),
        "estimated_contact_ratio": estimated_contact_ratio,
        "low_visibility_contact_frames": low_visibility_frames,
        "low_visibility_contact_count": len(low_visibility_frames),
        "complete_stride_count": complete_stride_count,
        "interval_variability_cv": interval_cv,
        "median_relative_interval_error": relative_error,
        "periodicity_score": periodicity_score,
        "stance_confirmation_score": stance_score,
        "confidence": confidence,
        "selection_score": selection_score,
    }


def _cadence_side_candidate(payload: dict[str, Any], side: str) -> dict[str, Any]:
    required = [f"{side}_heel", f"{side}_foot_index"]
    quality = quality_for_frames(payload, required)
    strike_frames, _ = detect_initial_contacts(payload, side)
    cadence_stats = _cadence_from_frames(payload, strike_frames)
    duplicate_filter_applied = False

    if cadence_stats:
        cadence = float(cadence_stats["cadence"])
        if cadence >= CADENCE_STRICT_DUPLICATE_REVIEW_SPM:
            filtered_frames = _deduplicate_short_intervals(payload, strike_frames, CADENCE_STRICT_DUPLICATE_INTERVAL_SEC)
            filtered_stats = _cadence_from_frames(payload, filtered_frames)
            if filtered_stats:
                strike_frames = filtered_frames
                cadence_stats = filtered_stats
                duplicate_filter_applied = True
        elif cadence >= CADENCE_DUPLICATE_REVIEW_SPM:
            filtered_frames = _deduplicate_short_intervals(payload, strike_frames, CADENCE_DUPLICATE_INTERVAL_SEC)
            filtered_stats = _cadence_from_frames(payload, filtered_frames)
            if filtered_stats:
                strike_frames = filtered_frames
                cadence_stats = filtered_stats
                duplicate_filter_applied = True

    estimated_frames: list[int] = []
    rejected_intervals: list[dict[str, Any]] = []
    if cadence_stats:
        strike_frames, estimated_frames, rejected_intervals = _repair_missing_contacts(payload, side, strike_frames)
        repaired_stats = _cadence_from_usable_intervals(payload, strike_frames, rejected_intervals)
        if repaired_stats:
            cadence_stats = repaired_stats

    sequence_quality = _cadence_sequence_quality(payload, side, strike_frames, estimated_frames, cadence_stats)
    return {
        "side": side,
        "quality": quality,
        "strike_frames": strike_frames,
        "estimated_frames": estimated_frames,
        "rejected_intervals": rejected_intervals,
        "cadence_stats": cadence_stats,
        "duplicate_filter_applied": duplicate_filter_applied,
        "sequence_quality": sequence_quality,
    }


def _candidate_summary(candidate: dict[str, Any]) -> dict[str, Any]:
    stats = candidate.get("cadence_stats")
    sequence_quality = candidate["sequence_quality"]
    return {
        "side": candidate["side"],
        "estimated_cadence_spm": stats.get("cadence") if stats else None,
        "frames": candidate["strike_frames"],
        "valid_contact_count": sequence_quality["valid_contact_count"],
        "estimated_contact_count": sequence_quality["estimated_contact_count"],
        "low_visibility_contact_count": sequence_quality["low_visibility_contact_count"],
        "complete_stride_count": sequence_quality["complete_stride_count"],
        "interval_variability_cv": sequence_quality["interval_variability_cv"],
        "median_relative_interval_error": sequence_quality["median_relative_interval_error"],
        "periodicity_score": sequence_quality["periodicity_score"],
        "stance_confirmation_score": sequence_quality["stance_confirmation_score"],
        "confidence": sequence_quality["confidence"],
        "selection_score": sequence_quality["selection_score"],
        "valid_frame_ratio": candidate["quality"]["valid_frame_ratio"],
    }


def _select_cadence_candidate(candidates: list[dict[str, Any]]) -> dict[str, Any] | None:
    viable = [candidate for candidate in candidates if candidate.get("cadence_stats") is not None]
    if not viable:
        return None
    reliable = [
        candidate
        for candidate in viable
        if candidate["sequence_quality"].get("interval_variability_cv") is not None
        and candidate["sequence_quality"]["interval_variability_cv"] <= CADENCE_MAX_RELIABLE_INTERVAL_CV
    ]
    selection_pool = reliable or viable
    return max(
        selection_pool,
        key=lambda candidate: (
            candidate["sequence_quality"]["selection_score"],
            candidate["sequence_quality"]["valid_contact_count"],
            candidate["sequence_quality"]["confidence"],
        ),
    )


def _initial_contact_events(
    frames: list[int],
    duplicate_filter_applied: bool = False,
    cadence_stats: dict[str, Any] | None = None,
    estimated_frames: list[int] | None = None,
    near_leg_selection: dict[str, Any] | None = None,
    cadence_leg_selection: dict[str, Any] | None = None,
) -> dict[str, Any]:
    estimated_frames = estimated_frames or []
    valid_frames = [frame for frame in frames if frame not in set(estimated_frames)]
    event = {
        "algorithm": "motion-based transition from airborne descent to supported backward foot motion",
        "frames": frames,
        "count": len(frames),
        "valid_frames": valid_frames,
        "valid_count": len(valid_frames),
        "estimated_frames": estimated_frames,
        "estimated_count": len(estimated_frames),
        "used_for": ["cadence"],
        "duplicate_filter_applied": duplicate_filter_applied,
    }
    if near_leg_selection is not None:
        event["near_leg_selection"] = near_leg_selection
    if cadence_leg_selection is not None:
        event["cadence_leg_selection"] = cadence_leg_selection
    if cadence_stats is not None:
        event["complete_stride_count"] = cadence_stats["complete_stride_count"]
        event["observed_contact_span_sec"] = cadence_stats["contact_span"]
        event["rejected_intervals"] = cadence_stats.get("rejected_intervals", [])
        event["uninterrupted_contact_runs"] = cadence_stats.get("uninterrupted_contact_runs", [])
    return {
        "initial_contacts": event
    }


def compute_cadence(payload: dict[str, Any], side_leg: str | None = None) -> dict[str, Any]:
    """Estimate cadence from the leg with the cleanest same-leg contact sequence."""
    near_leg_selection = select_near_leg(payload, side_leg)
    thresholds = {"low_min_spm": CADENCE_LOW_SPM, "moderate_min_spm": CADENCE_MODERATE_SPM}
    candidates = [_cadence_side_candidate(payload, side) for side in ("left", "right")]
    selected = _select_cadence_candidate(candidates)
    candidate_summaries = [_candidate_summary(candidate) for candidate in candidates]
    if selected is None:
        quality = max((candidate["quality"] for candidate in candidates), key=lambda item: item["confidence"])
        return insufficient_metric(
            "cadence",
            "side",
            quality,
            thresholds,
            {
                "initial_contacts": {
                    "algorithm": "motion-based contact detection on both legs; no viable cadence sequence",
                    "frames": [],
                    "count": 0,
                    "used_for": ["cadence"],
                    "near_leg_selection": near_leg_selection,
                    "cadence_leg_candidates": candidate_summaries,
                    "challenge_case_label": "foot-occlusion challenge case",
                }
            },
        )

    side = str(selected["side"])
    quality = selected["quality"]
    strike_frames = selected["strike_frames"]
    estimated_frames = selected["estimated_frames"]
    cadence_stats = selected["cadence_stats"]
    sequence_quality = selected["sequence_quality"]
    duplicate_filter_applied = bool(selected["duplicate_filter_applied"])
    cadence_leg_selection = {
        "algorithm": "select leg with cleaner cadence contact sequence",
        "selected_leg": side,
        "near_leg_for_angle_metrics": near_leg_selection["side"],
        "selected_leg_matches_near_leg": side == near_leg_selection["side"],
        "criteria": [
            "more valid contacts",
            "stride intervals closer to periodic",
            "fewer low-visibility contact frames",
            "lower interval variability",
            "stronger stance confirmation",
        ],
        "selected_sequence_quality": sequence_quality,
        "candidates": candidate_summaries,
        "challenge_case_label": "foot-occlusion challenge case",
    }

    if cadence_stats is None or sequence_quality["confidence"] < CADENCE_LOW_CONFIDENCE:
        return insufficient_metric(
            "cadence",
            "side",
            quality,
            thresholds,
            _initial_contact_events(
                strike_frames,
                duplicate_filter_applied,
                cadence_stats,
                estimated_frames,
                near_leg_selection,
                cadence_leg_selection,
            ),
        )
    cadence = float(cadence_stats["cadence"])

    risk = _classify_cadence(cadence)
    messages = {
        "low": "Cadence is within the MVP expected range.",
        "moderate": "Cadence is moderately below the MVP expected range.",
        "high": "Cadence is below the MVP expected range.",
    }
    warnings = [
        MVP_WARNING,
        "Cadence is estimated from the cleaner same-leg initial-contact sequence, not necessarily the near-camera leg.",
    ]
    if duplicate_filter_applied:
        warnings.append("Short same-foot intervals were deduplicated to reduce landmark jitter double-counting.")
    if estimated_frames:
        warnings.append("Likely missing same-leg contacts were inserted from weak motion evidence.")
    if sequence_quality["estimated_contact_ratio"] >= 0.4:
        warnings.append("A large share of contacts was inferred; treat this cadence as low confidence and review the event frames.")
    if cadence_stats.get("rejected_intervals", []):
        warnings.append("Long intervals without weak contact evidence were excluded from cadence estimation.")
    if side != near_leg_selection["side"]:
        warnings.append("Cadence used the better-tracked leg because the near-camera leg contact sequence was less reliable.")
    if sequence_quality["confidence"] < CADENCE_REVIEW_CONFIDENCE:
        warnings.append("Cadence contact-sequence confidence is low; review this foot-occlusion challenge case.")

    return {
        "metric": "cadence",
        "view": "side",
        "status": "ok",
        "value": {
            "estimated_cadence_spm": cadence,
            "analyzed_leg": side,
            "near_leg_selection": near_leg_selection,
            "cadence_leg_selection": cadence_leg_selection,
            "cadence_sequence_confidence": sequence_quality["confidence"],
            "foot_strike_event_count": len(strike_frames),
            "complete_stride_count": cadence_stats["complete_stride_count"],
            "observed_contact_span_sec": cadence_stats["contact_span"],
            "mean_single_leg_stride_interval_sec": cadence_stats["mean_interval"],
            "single_leg_stride_intervals_sec": cadence_stats["stride_intervals"],
            "instantaneous_cadence_spm": cadence_stats["instantaneous_cadences"],
            "estimated_contact_count": len(estimated_frames),
            "estimated_contact_frames": estimated_frames,
            "rejected_stride_interval_count": len(cadence_stats.get("rejected_intervals", [])),
            "rejected_stride_intervals": cadence_stats.get("rejected_intervals", []),
            "uninterrupted_contact_runs": cadence_stats.get("uninterrupted_contact_runs", []),
            "calculation_method": "120 * complete_stride_count / observed_contact_span_sec",
        },
        "risk_level": risk,
        "thresholds": thresholds,
        "message": messages[risk],
        "quality": quality,
        "events": _initial_contact_events(
            strike_frames,
            duplicate_filter_applied,
            cadence_stats,
            estimated_frames,
            near_leg_selection,
            cadence_leg_selection,
        ),
        "warnings": warnings,
    }
