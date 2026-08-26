"""Compatibility exports for gait event detection.

New gait-event implementation code lives in running_metrics.gait.* modules.
This facade keeps existing imports stable for metrics and tests.
"""

from __future__ import annotations

from running_metrics.gait.gait_events import (
    create_stance_phases,
    detect_foot_strike_frames,
    detect_initial_contact_frames,
    detect_lowest_foot_strike_frames,
    detect_toe_off_frames,
    detect_toe_offs,
)
from running_metrics.gait.midstance import (
    detect_midstance,
    detect_midstance_frames,
    detect_pelvis_low_midstance,
    detect_pelvis_low_midstance_frames,
    knee_flexion_at_frame,
    pelvis_height_at_frame,
)
from running_metrics.gait.models import GaitEvent, StancePhase

__all__ = [
    "GaitEvent",
    "StancePhase",
    "create_stance_phases",
    "detect_foot_strike_frames",
    "detect_initial_contact_frames",
    "detect_lowest_foot_strike_frames",
    "detect_midstance",
    "detect_midstance_frames",
    "detect_pelvis_low_midstance",
    "detect_pelvis_low_midstance_frames",
    "detect_toe_off_frames",
    "detect_toe_offs",
    "knee_flexion_at_frame",
    "pelvis_height_at_frame",
]
