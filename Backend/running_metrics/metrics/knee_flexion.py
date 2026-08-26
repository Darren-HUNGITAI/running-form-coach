"""Knee flexion metric for side-view landmark JSON."""

from __future__ import annotations

from statistics import median
from typing import Any

from running_metrics.config import KNEE_FLEXION_CLINICAL_REFERENCE_DEG, MVP_WARNING
from running_metrics.gait.midstance import analyze_stance_knee_flexion
from running_metrics.gait_events import create_stance_phases, detect_initial_contact_frames, detect_toe_off_frames
from running_metrics.geometry import safe_mean
from running_metrics.report import insufficient_metric, quality_for_frames
from running_metrics.side_view import choose_side_leg

MIN_STANCE_FRAME_COUNT = 3
STANCE_PEAK_TRIM_FRACTION = 0.10


def _trimmed_stance_mean(
    phase_analyses: list[dict[str, Any]],
) -> tuple[float, list[dict[str, Any]], list[dict[str, Any]]]:
    """Return a symmetric 10% trimmed mean and an audit of excluded phases."""
    ordered = sorted(phase_analyses, key=lambda analysis: float(analysis["value_deg"]))
    trim_count = int(len(ordered) * STANCE_PEAK_TRIM_FRACTION)
    if len(ordered) - 2 * trim_count < 3:
        trim_count = 0

    retained = ordered[trim_count : len(ordered) - trim_count if trim_count else None]
    excluded = ordered[:trim_count] + (ordered[-trim_count:] if trim_count else [])
    excluded_ids = {id(analysis) for analysis in excluded}
    for analysis in phase_analyses:
        is_excluded = id(analysis) in excluded_ids
        analysis["excluded_from_video_mean"] = is_excluded
        analysis["video_mean_exclusion_reason"] = (
            "excluded by symmetric 10 percent tail trimming"
            if is_excluded
            else None
        )

    retained_mean = safe_mean(
        [float(analysis["value_deg"]) for analysis in retained]
    )
    return float(retained_mean or 0.0), retained, excluded


def _analysis_events(payload: dict[str, Any], side: str) -> tuple[list[dict[str, Any]], bool, dict[str, Any]]:
    contacts = detect_initial_contact_frames(payload, side)
    toe_offs = detect_toe_off_frames(payload, side, contacts)
    phases = create_stance_phases(contacts, toe_offs)
    valid_phases = [
        phase
        for phase in phases
        if phase.toe_off - phase.initial_contact + 1 >= MIN_STANCE_FRAME_COUNT
    ]
    rejected_phases = [
        {
            "initial_contact_frame": phase.initial_contact,
            "toe_off_frame": phase.toe_off,
            "frame_count": phase.toe_off - phase.initial_contact + 1,
            "reason": f"stance phase shorter than {MIN_STANCE_FRAME_COUNT} frames",
        }
        for phase in phases
        if phase.toe_off - phase.initial_contact + 1 < MIN_STANCE_FRAME_COUNT
    ]
    phase_analyses = [
        analysis
        for phase in valid_phases
        if (analysis := analyze_stance_knee_flexion(payload, side, phase)) is not None
    ]
    midstance_frames = [int(analysis["frame"]) for analysis in phase_analyses]
    if midstance_frames:
        return phase_analyses, False, {
            "initial_contacts": {
                "algorithm": "motion-based transition from airborne descent to supported backward foot motion",
                "frames": contacts,
                "count": len(contacts),
            },
            "toe_offs": {
                "algorithm": "motion-based end of supported foot contact",
                "frames": toe_offs,
                "count": len(toe_offs),
            },
            "midstance": {
                "algorithm": "maximum cleaned knee flexion angle within stance phase",
                "frames": midstance_frames,
                "count": len(midstance_frames),
                "used_for": ["knee_flexion"],
                "stance_intervals": phase_analyses,
                "gross_repair_trigger_deg": 80.0,
                "assignment_review_trigger_deg": 60.0,
                "gross_repair_rule": "run full-chain physical-leg assignment reconstruction only after a stance raw peak reaches the assignment-review threshold",
                "temporal_filter": "five-frame Hampel and geometry rejection followed by interpolation",
                "video_aggregation": "arithmetic mean after symmetric 10 percent tail trimming",
                "rejected_stance_intervals": rejected_phases,
            },
        }

    return [], False, {
        "initial_contacts": {
            "algorithm": "motion-based transition from airborne descent to supported backward foot motion",
            "frames": contacts,
            "count": len(contacts),
        },
        "toe_offs": {
            "algorithm": "motion-based end of supported foot contact",
            "frames": toe_offs,
            "count": len(toe_offs),
        },
        "midstance": {
            "algorithm": "maximum cleaned knee flexion angle within stance phase",
            "frames": [],
            "count": 0,
            "used_for": ["knee_flexion"],
            "stance_intervals": [],
            "rejected_stance_intervals": rejected_phases,
        },
    }


def compute_knee_flexion(payload: dict[str, Any], side_leg: str | None = None) -> dict[str, Any]:
    """Compute maximum stance-phase knee flexion for the selected side leg."""
    side = choose_side_leg(payload, side_leg)
    required = [f"{side}_hip", f"{side}_knee", f"{side}_ankle"]
    thresholds = {
        "clinical_reference_deg": KNEE_FLEXION_CLINICAL_REFERENCE_DEG,
        "validated_abnormal_threshold": None,
    }
    quality = quality_for_frames(payload, required)
    if quality["valid_frame_ratio"] < 0.6:
        return insufficient_metric("knee_flexion", "side", quality, thresholds)

    phase_analyses, _, events = _analysis_events(payload, side)
    values = [float(analysis["value_deg"]) for analysis in phase_analyses]

    if not values:
        return insufficient_metric("knee_flexion", "side", quality, thresholds, events)

    median_value = median(values)
    arithmetic_mean = safe_mean(values) or 0.0
    trimmed_mean, retained_phases, excluded_extreme_phases = _trimmed_stance_mean(
        phase_analyses
    )
    repaired_phases = [
        analysis
        for analysis in phase_analyses
        if analysis.get("repair", {}).get("status") == "repaired"
    ]
    failed_repair_phases = [
        analysis
        for analysis in phase_analyses
        if analysis.get("repair", {}).get("status") == "failed"
    ]
    replaced_phases = [
        analysis for analysis in phase_analyses if analysis.get("filter_replacements")
    ]
    filtered_ratio = len(replaced_phases) / len(phase_analyses)
    sequence_confidence = (
        "low"
        if failed_repair_phases or filtered_ratio > 0.40
        else "moderate"
        if repaired_phases or filtered_ratio > 0.20
        else "high"
    )
    warnings = [
        MVP_WARNING,
        "Approximately 45 degrees is a clinical reference, not a validated single abnormal threshold.",
        "Running speed can change maximum stance-phase knee flexion.",
    ]
    if len(values) < 3:
        warnings.append("Fewer than three valid stance phases were available; interpret the video average with caution.")
    if repaired_phases:
        warnings.append("Suspicious high-flexion stance phases used conditional full-chain physical-leg assignment reconstruction.")
    if replaced_phases:
        warnings.append("Non-persistent temporal or segment-geometry outliers were replaced before peak extraction.")
    if sequence_confidence == "low":
        warnings.append("Knee-flexion sequence confidence is low because too many stance phases required repair or filtering.")

    return {
        "metric": "knee_flexion",
        "view": "side",
        "status": "ok",
        "value": {
            "mean_knee_flexion_deg": trimmed_mean,
            "median_knee_flexion_deg": median_value,
            "trimmed_mean_knee_flexion_deg": trimmed_mean,
            "arithmetic_mean_cleaned_knee_flexion_deg": arithmetic_mean,
            "min_knee_flexion_deg": min(values),
            "max_knee_flexion_deg": max(values),
            "clinical_reference_deg": KNEE_FLEXION_CLINICAL_REFERENCE_DEG,
            "angle_definition": "180 degrees minus the hip-knee-ankle angle in pixel-corrected image coordinates",
            "coordinate_scale_source": "payload_width_height" if payload.get("width") and payload.get("height") else "unit_scale_dimensions_unavailable",
            "analyzed_leg": side,
            "stance_phase_count": len(phase_analyses),
            "per_stance_maximum_knee_flexion_deg": values,
            "video_aggregation_method": "arithmetic mean after symmetric 10 percent tail trimming",
            "stance_peak_trim_fraction_per_tail": STANCE_PEAK_TRIM_FRACTION,
            "retained_stance_count_for_video_mean": len(retained_phases),
            "excluded_extreme_stance_count": len(excluded_extreme_phases),
            "excluded_extreme_stances": [
                {
                    "initial_contact_frame": int(analysis["initial_contact_frame"]),
                    "toe_off_frame": int(analysis["toe_off_frame"]),
                    "peak_frame": int(analysis["frame"]),
                    "value_deg": float(analysis["value_deg"]),
                    "reason": "symmetric 10 percent tail trimming",
                }
                for analysis in excluded_extreme_phases
            ],
            "gross_repaired_stance_count": len(repaired_phases),
            "assignment_reconstructed_stance_count": len(repaired_phases),
            "failed_repair_stance_count": len(failed_repair_phases),
            "temporally_filtered_stance_count": len(replaced_phases),
            "knee_flexion_sequence_confidence": sequence_confidence,
        },
        "risk_level": None,
        "thresholds": thresholds,
        "message": f"Trimmed mean maximum stance-phase knee flexion is {trimmed_mean:.1f} degrees; approximately 45 degrees is a clinical reference.",
        "quality": quality,
        "events": events,
        "warnings": warnings,
    }
