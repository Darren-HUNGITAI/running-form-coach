import '../../data/models/metric_def.dart';
import '../../data/models/session.dart';

/// Implements the interface's `getSessionsForDirection(isPosterior)` (script
/// section, ~line 2254). Side View trends are per-leg (Left/Right), so
/// there's no combined view — matches the original's `historySideSub` logic.
List<Session> sessionsForDirection(
  List<Session> all, {
  required bool isPosterior,
  required bool isLeft,
}) {
  final filtered = all.where((s) {
    if (s.isPosterior != isPosterior) return false;
    if (!isPosterior) {
      final sIsLeft = s.viewType == 'side_left';
      final sIsRight = s.viewType == 'side_right';
      if (!sIsLeft && !sIsRight) return false;
      return isLeft ? sIsLeft : sIsRight;
    }
    return true;
  }).toList();
  // the interface: `.slice().reverse()` — chronological, oldest first, for charting left-to-right.
  return filtered.reversed.toList();
}

/// Implements the interface's `metricDistanceFromGood(value, def)`.
num metricDistanceFromGood(num value, MetricDef def) {
  if (value < def.goodMin) return def.goodMin - value;
  if (value > def.goodMax) return value - def.goodMax;
  return 0;
}

class ScoreDelta {
  const ScoreDelta({required this.diff, required this.up});

  final num diff;
  final bool up;
}

/// Implements the interface's `formatScoreDelta(first, last)`.
ScoreDelta formatScoreDelta(num first, num last) {
  final diff = ((last - first) * 10).round() / 10;
  return ScoreDelta(diff: diff, up: diff >= 0);
}

class MetricDelta {
  const MetricDelta({
    required this.diffDisplay,
    required this.up,
    required this.improved,
  });

  final String diffDisplay;
  final bool up;
  final bool improved;
}

/// Implements the interface's `formatMetricDelta(def, first, last)`.
MetricDelta formatMetricDelta(MetricDef def, num first, num last) {
  final diff = last - first;
  final up = diff >= 0;
  final improved =
      metricDistanceFromGood(last, def) <= metricDistanceFromGood(first, def);
  final diffDisplay =
      formatMetricValue(diff.abs(), def) +
      (def.stacked ? ' ${def.unit}' : def.unit);
  return MetricDelta(
    diffDisplay: '${up ? '+' : '-'}$diffDisplay',
    up: up,
    improved: improved,
  );
}
