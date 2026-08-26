"""Canonical names and wire units for the five side-view metrics."""

KNEE_FLEXION = "膝關節屈曲度"
TRUNK_FORWARD_LEAN = "軀幹前傾角度"
CADENCE = "步頻"
OVERSTRIDE = "過度跨步"
VERTICAL_OSCILLATION = "垂直振幅"

SIDE_VIEW_METRIC_NAMES = (
    KNEE_FLEXION,
    TRUNK_FORWARD_LEAN,
    CADENCE,
    OVERSTRIDE,
    VERTICAL_OSCILLATION,
)

SIDE_VIEW_METRIC_UNITS = {
    KNEE_FLEXION: "degree",
    TRUNK_FORWARD_LEAN: "degree",
    CADENCE: "spm",
    OVERSTRIDE: "normalized_score",
    VERTICAL_OSCILLATION: "normalized_score",
}
