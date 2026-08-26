"""Shared gait event result models."""

from __future__ import annotations

from dataclasses import dataclass


@dataclass(frozen=True)
class GaitEvent:
    """A frame-level gait event estimate."""

    frame: int
    confidence: float
    event_type: str


@dataclass(frozen=True)
class StancePhase:
    """A paired stance interval with an optional midstance frame."""

    initial_contact: int
    toe_off: int
    midstance: int | None = None
