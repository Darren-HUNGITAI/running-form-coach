import 'package:flutter_riverpod/flutter_riverpod.dart';

enum TrimHandle { start, end }

/// New feature (not in the interface): before a raw clip goes to Analyzing, the
/// user drags two handles to pick the 10-30s window that best represents
/// their running form — kept short so backend analysis has less to process.
/// Bounds match the Record/Upload guideline copy ("Record 10-30 seconds"),
/// so a clip recorded/uploaded within guidelines starts out fully selected.
class TrimState {
  const TrimState({
    this.ready = false,
    this.totalDuration = Duration.zero,
    this.trimStart = Duration.zero,
    this.trimEnd = Duration.zero,
    this.activeHandle,
  });

  final bool ready;
  final Duration totalDuration;
  final Duration trimStart;
  final Duration trimEnd;
  final TrimHandle? activeHandle;

  Duration get selectedLength => trimEnd - trimStart;

  TrimState copyWith({
    bool? ready,
    Duration? totalDuration,
    Duration? trimStart,
    Duration? trimEnd,
    Object? activeHandle = _unset,
  }) {
    return TrimState(
      ready: ready ?? this.ready,
      totalDuration: totalDuration ?? this.totalDuration,
      trimStart: trimStart ?? this.trimStart,
      trimEnd: trimEnd ?? this.trimEnd,
      activeHandle: identical(activeHandle, _unset)
          ? this.activeHandle
          : activeHandle as TrimHandle?,
    );
  }
}

const _unset = Object();

class TrimController extends StateNotifier<TrimState> {
  TrimController() : super(const TrimState());

  static const minWindow = Duration(seconds: 10);
  static const maxWindow = Duration(seconds: 30);

  /// Called once the source video's real duration is known (probed via
  /// `video_player`). Defaults to the first `min(duration, 30s)` — if the
  /// clip already follows the 10-30s recording guideline, that's the whole
  /// clip; if it's longer, the user narrows it down from there.
  void initialize(Duration totalDuration) {
    final end = totalDuration < maxWindow ? totalDuration : maxWindow;
    state = TrimState(
      ready: true,
      totalDuration: totalDuration,
      trimStart: Duration.zero,
      trimEnd: end,
    );
  }

  void setActiveHandle(TrimHandle? handle) {
    state = state.copyWith(activeHandle: handle);
  }

  /// Clamped so the window stays within [minWindow, maxWindow] and inside
  /// [0, totalDuration]. If the source clip is itself shorter than
  /// minWindow, the window can't reach 10s — it just collapses to the whole
  /// clip (edge case: someone recorded/uploaded outside the guideline).
  void dragStart(Duration proposedStart) {
    final lowerBound = _clampNonNegative(state.trimEnd - maxWindow);
    final upperBound = _maxDuration(
      _clampNonNegative(state.trimEnd - minWindow),
      Duration.zero,
    );
    final clamped = _clampDuration(
      proposedStart,
      lowerBound,
      upperBound < lowerBound ? lowerBound : upperBound,
    );
    state = state.copyWith(trimStart: clamped);
  }

  void dragEnd(Duration proposedEnd) {
    final upperBound = _minDuration(
      state.trimStart + maxWindow,
      state.totalDuration,
    );
    final lowerBound = _minDuration(
      state.trimStart + minWindow,
      state.totalDuration,
    );
    final clamped = _clampDuration(
      proposedEnd,
      lowerBound > upperBound ? upperBound : lowerBound,
      upperBound,
    );
    state = state.copyWith(trimEnd: clamped);
  }

  Duration _clampNonNegative(Duration d) =>
      d < Duration.zero ? Duration.zero : d;
  Duration _maxDuration(Duration a, Duration b) => a > b ? a : b;
  Duration _minDuration(Duration a, Duration b) => a < b ? a : b;
  Duration _clampDuration(Duration value, Duration lower, Duration upper) {
    if (value < lower) return lower;
    if (value > upper) return upper;
    return value;
  }
}

final trimControllerProvider = StateNotifierProvider<TrimController, TrimState>(
  (ref) => TrimController(),
);
