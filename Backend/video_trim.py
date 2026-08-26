from dataclasses import dataclass
import math


MIN_TRIM_SECONDS = 10.0
MAX_TRIM_SECONDS = 30.0
_DURATION_TOLERANCE_SECONDS = 0.25


@dataclass(frozen=True)
class AnalysisWindow:
    start_seconds: float
    end_seconds: float

    @property
    def duration_seconds(self) -> float:
        return self.end_seconds - self.start_seconds


@dataclass(frozen=True)
class AnalysisFrameWindow:
    start_frame: int
    frame_count: int


def analysis_frame_window(
    analysis_window: AnalysisWindow,
    *,
    fps: float,
    max_duration_seconds: float,
) -> AnalysisFrameWindow:
    """Map an analysis window to the exact legacy frame-selection behavior."""
    if fps <= 0 or max_duration_seconds <= 0:
        raise ValueError("影片幀率與最大分析時間必須大於 0。")
    selected_duration = min(
        analysis_window.duration_seconds,
        max_duration_seconds,
    )
    return AnalysisFrameWindow(
        start_frame=max(0, int(round(analysis_window.start_seconds * fps))),
        # Preserve the existing extractor's truncation at fractional frame rates.
        frame_count=int(fps * selected_duration),
    )


def validate_analysis_window(
    *,
    source_duration_seconds: float,
    trim_start_seconds: float | None,
    trim_end_seconds: float | None,
) -> AnalysisWindow:
    values = [source_duration_seconds]
    if trim_start_seconds is not None:
        values.append(trim_start_seconds)
    if trim_end_seconds is not None:
        values.append(trim_end_seconds)
    if not all(math.isfinite(value) for value in values):
        raise ValueError("影片與裁切時間必須是有效數字。")

    if source_duration_seconds < MIN_TRIM_SECONDS:
        raise ValueError("原始影片長度至少需要 10 秒。")

    start_seconds = trim_start_seconds if trim_start_seconds is not None else 0.0
    end_seconds = (
        trim_end_seconds
        if trim_end_seconds is not None
        else min(source_duration_seconds, start_seconds + MAX_TRIM_SECONDS)
    )

    if start_seconds < 0:
        raise ValueError("裁切開始時間不可小於 0 秒。")
    if end_seconds > source_duration_seconds + _DURATION_TOLERANCE_SECONDS:
        raise ValueError("裁切結束時間不可超過原始影片長度。")
    end_seconds = min(end_seconds, source_duration_seconds)
    if end_seconds <= start_seconds:
        raise ValueError("裁切結束時間必須晚於開始時間。")

    window = AnalysisWindow(
        start_seconds=float(start_seconds),
        end_seconds=float(end_seconds),
    )
    if not MIN_TRIM_SECONDS <= window.duration_seconds <= MAX_TRIM_SECONDS:
        raise ValueError("裁切片段長度需介於 10 至 30 秒之間。")
    return window
