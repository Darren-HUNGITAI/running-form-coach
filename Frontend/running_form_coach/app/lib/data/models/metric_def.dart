import '../../core/i18n/i18n_strings.dart';
import 'session.dart';

/// Display metadata for a running-form metric.
///
/// The bundled ranges are demonstration values, not clinically validated
/// thresholds. Production values should come from the analysis API.
class MetricDef {
  const MetricDef({
    required this.key,
    required this.tag,
    required this.titleEn,
    required this.titleZh,
    required this.subtitleEn,
    required this.subtitleZh,
    required this.illustration,
    required this.unit,
    required this.stacked,
    required this.goodMin,
    required this.goodMax,
    required this.description,
    required this.range,
    required this.tipGood,
    required this.tipImprove,
  });

  final String key;
  final String tag;
  final String titleEn;
  final String titleZh;
  final String subtitleEn;
  final String subtitleZh;

  /// FontAwesome icon name shown on the decorative metric tile.
  final String illustration;
  final String unit;

  /// Whether value and unit render on separate lines.
  final bool stacked;
  final num goodMin;
  final num goodMax;
  final String description;
  final String range;
  final String tipGood;
  final String tipImprove;

  String title(AppLocale locale) => locale == AppLocale.zh ? titleZh : titleEn;
  String subtitle(AppLocale locale) =>
      locale == AppLocale.zh ? subtitleZh : subtitleEn;
}

enum MetricStatus { measured, good, moderate, slightlyHigh, insufficientData }

String formatMetricValue(num value, MetricDef def) {
  if (def.unit == '%') return _formatPercentage(value);
  return def.unit == 'cm' ? value.toStringAsFixed(1) : value.round().toString();
}

String formatSessionMetric(
  SessionMetric metric,
  MetricDef def, {
  String insufficientLabel = '—',
}) {
  if (!metric.hasValue) return insufficientLabel;
  if (metric.unit == 'normalized_score') {
    return '${_formatPercentage(metric.value!)}%';
  }
  if (metric.unit == 'degree') {
    return '${metric.value!.toStringAsFixed(1)}°';
  }
  return formatMetricValue(metric.value!, def) +
      (def.stacked ? ' ${def.unit}' : def.unit);
}

String _formatPercentage(num normalizedValue) {
  final percentage = normalizedValue * 100;
  final truncated = ((percentage + 1e-9) * 10).floor() / 10;
  return truncated.toStringAsFixed(1);
}

MetricStatus metricStatusFromSessionMetric(SessionMetric metric) {
  return switch (metric.status) {
    SessionMetricStatus.measured => MetricStatus.measured,
    SessionMetricStatus.normal => MetricStatus.good,
    SessionMetricStatus.warning => MetricStatus.moderate,
    SessionMetricStatus.critical => MetricStatus.slightlyHigh,
    SessionMetricStatus.insufficientData => MetricStatus.insufficientData,
  };
}

String metricStatusLabelKey(MetricStatus status) {
  return switch (status) {
    MetricStatus.measured => 'status.measured',
    MetricStatus.good => 'status.good',
    MetricStatus.moderate => 'status.moderate',
    MetricStatus.slightlyHigh => 'status.slightlyHigh',
    MetricStatus.insufficientData => 'status.insufficientData',
  };
}

String metricStatusLabelKeyForDef(MetricStatus status, MetricDef def) {
  if (isPosteriorMetricDef(def)) {
    return switch (status) {
      MetricStatus.measured => 'status.measured',
      MetricStatus.good => 'status.reference',
      MetricStatus.moderate => 'status.attention',
      MetricStatus.slightlyHigh => 'status.priorityReview',
      MetricStatus.insufficientData => 'status.insufficientData',
    };
  }
  return metricStatusLabelKey(status);
}

bool isPosteriorMetricDef(MetricDef def) =>
    def.key == 'pelvicTilt' || def.key == 'trunkRotation';

String resolveMetricTitle(
  MetricDef def,
  SessionMetric? detail,
  AppLocale locale,
) {
  final backendTitle = locale == AppLocale.zh ? detail?.nameZh : detail?.nameEn;
  return backendTitle ?? def.title(locale);
}
