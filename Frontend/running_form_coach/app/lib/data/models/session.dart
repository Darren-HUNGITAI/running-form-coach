import 'analysis_video.dart';
import 'report_source.dart';
import '../../core/i18n/i18n_strings.dart';
import 'camera_direction.dart';

/// Implements the interface's `sessionHistory` entries (script section, ~line 1634).
class Session {
  const Session({
    this.historyId,
    this.recordedAt,
    required this.viewType,
    required this.date,
    required this.time,
    required this.daysAgo,
    required this.score,
    required this.metrics,
    this.metricDetails = const {},
    this.formScore,
    this.analysisVideo = const AnalysisVideoMetadata(),
    this.reportZh = '',
    this.reportEn = '',
    this.reportSource = ReportSource.unknown,
    this.reportFallbackReason,
  });

  final int? historyId;
  final DateTime? recordedAt;
  final String viewType;
  final String date;
  final String time;
  final int daysAgo;

  /// Rounded display value. Backend form scores retain their one-decimal
  /// source value in [formScore]; older persisted/demo sessions may only have
  /// this integer field.
  final int? score;

  /// Metric key (e.g. `kneeFlexion`, `pelvicTilt`) → raw value.
  final Map<String, num> metrics;

  /// Status-aware API readings. Raw values remain in [metrics] for charting;
  /// a missing value is represented here instead of being coerced to zero.
  final Map<String, SessionMetric> metricDetails;
  final SessionFormScore? formScore;
  final AnalysisVideoMetadata analysisVideo;
  final String reportZh;
  final String reportEn;
  final ReportSource reportSource;
  final String? reportFallbackReason;

  AnalysisVideoStatus get analysisVideoStatus => analysisVideo.status;
  Uri? get analysisVideoUrl => analysisVideo.url;
  DateTime? get analysisVideoExpiresAt => analysisVideo.expiresAt;

  SessionMetric? metricDetail(String key) => metricDetails[key];
  String report(AppLocale locale) =>
      locale == AppLocale.zh ? reportZh : reportEn;

  bool get isPosterior => viewType == 'rear';
  String directionLabel(AppLocale locale) =>
      captureViewModeFromViewType(viewType).label(locale);
  int? get displayScore {
    if (formScore case final backendScore?) return backendScore.displayValue;
    return isPosterior ? null : score;
  }

  num? get trendScore {
    if (formScore case final backendScore?) {
      return backendScore.isAvailable ? backendScore.value : null;
    }
    return isPosterior ? null : score;
  }

  bool get shouldDisplayScoreCoverage => !isPosterior && formScore != null;
}

class SessionFormScore {
  const SessionFormScore({
    required this.status,
    required this.value,
    required this.scoreCoverage,
    required this.warnings,
    required this.components,
    this.algorithmVersion,
  });

  final String status;
  final double? value;
  final int scoreCoverage;
  final List<BilingualWarning> warnings;
  final Map<String, SessionFormScoreComponent> components;
  final String? algorithmVersion;

  bool get isAvailable => status == 'ok' && value != null;
  int? get displayValue => isAvailable ? value!.round() : null;

  factory SessionFormScore.fromApi(Map<dynamic, dynamic> json) {
    final rawValue = json['value'];
    final rawCoverage = json['score_coverage'];
    final rawWarnings = json['warnings'];
    final rawComponents = json['components'];
    return SessionFormScore(
      status: json['status'] is String
          ? json['status'] as String
          : 'insufficient_data',
      value: rawValue is num ? rawValue.toDouble() : null,
      scoreCoverage: rawCoverage is num ? rawCoverage.round() : 0,
      warnings: _parseBilingualWarnings(rawWarnings),
      components: _parseFormScoreComponents(rawComponents),
      algorithmVersion: _nonEmptyString(json['algorithm_version']),
    );
  }
}

class SessionFormScoreComponent {
  const SessionFormScoreComponent({
    required this.status,
    required this.assessment,
    required this.score,
    required this.weight,
    required this.assessmentTextZh,
    required this.assessmentTextEn,
    required this.referenceTextZh,
    required this.referenceTextEn,
  });

  final String status;
  final String? assessment;
  final num? score;
  final double weight;
  final String? assessmentTextZh;
  final String? assessmentTextEn;
  final String? referenceTextZh;
  final String? referenceTextEn;

  bool get isAvailable => status == 'ok' && assessment != null;

  factory SessionFormScoreComponent.fromApi(Map<dynamic, dynamic> json) {
    return SessionFormScoreComponent(
      status: json['status'] is String
          ? json['status'] as String
          : 'insufficient_data',
      assessment: _nonEmptyString(json['assessment']),
      score: json['score'] is num ? json['score'] as num : null,
      weight: json['weight'] is num ? (json['weight'] as num).toDouble() : 0,
      assessmentTextZh: _nonEmptyString(json['assessment_text_zh']),
      assessmentTextEn: _nonEmptyString(json['assessment_text_en']),
      referenceTextZh: _nonEmptyString(json['reference_text_zh']),
      referenceTextEn: _nonEmptyString(json['reference_text_en']),
    );
  }
}

Map<String, SessionFormScoreComponent> _parseFormScoreComponents(dynamic raw) {
  if (raw is! Map) return const {};
  final components = <String, SessionFormScoreComponent>{};
  for (final entry in raw.entries) {
    if (entry.key is String && entry.value is Map) {
      components[entry.key as String] = SessionFormScoreComponent.fromApi(
        entry.value as Map,
      );
    }
  }
  return components;
}

enum SessionMetricStatus {
  measured,
  normal,
  warning,
  critical,
  insufficientData,
}

class BilingualWarning {
  const BilingualWarning({
    required this.code,
    required this.textZh,
    required this.textEn,
    required this.params,
  });

  final String code;
  final String textZh;
  final String textEn;
  final Map<String, dynamic> params;

  String text(AppLocale locale) => locale == AppLocale.zh ? textZh : textEn;

  factory BilingualWarning.fromApi(Map<dynamic, dynamic> json) {
    return BilingualWarning(
      code: _nonEmptyString(json['code']) ?? 'metric_quality_notice',
      textZh: _nonEmptyString(json['text_zh']) ?? '',
      textEn: _nonEmptyString(json['text_en']) ?? '',
      params: json['params'] is Map
          ? Map<String, dynamic>.from(json['params'] as Map)
          : const {},
    );
  }
}

List<BilingualWarning> _parseBilingualWarnings(dynamic raw) {
  if (raw is! List) return const [];
  return [
        for (final warning in raw)
          if (warning is Map) BilingualWarning.fromApi(warning),
      ]
      .where(
        (warning) => warning.textZh.isNotEmpty && warning.textEn.isNotEmpty,
      )
      .toList(growable: false);
}

class SessionMetric {
  const SessionMetric({
    required this.value,
    required this.status,
    required this.unit,
    required this.confidence,
    required this.warnings,
    required this.diagnostics,
    required this.algorithmVersion,
    this.nameZh,
    this.nameEn,
  });

  final num? value;
  final SessionMetricStatus status;
  final String unit;
  final double confidence;
  final List<BilingualWarning> warnings;
  final Map<String, dynamic> diagnostics;
  final String? algorithmVersion;
  final String? nameZh;
  final String? nameEn;

  bool get hasValue =>
      status != SessionMetricStatus.insufficientData && value != null;

  factory SessionMetric.fromApi(Map<dynamic, dynamic> json) {
    final status = switch (json['status']) {
      'ok' => SessionMetricStatus.measured,
      'normal' => SessionMetricStatus.normal,
      'warning' => SessionMetricStatus.warning,
      'critical' => SessionMetricStatus.critical,
      _ => SessionMetricStatus.insufficientData,
    };
    final rawValue = json['value'];
    final rawWarnings = json['warnings'];
    final rawDiagnostics = json['diagnostics'];
    return SessionMetric(
      value: rawValue is num ? rawValue : null,
      status: status,
      unit: json['unit'] is String ? json['unit'] as String : '',
      confidence: json['confidence'] is num
          ? (json['confidence'] as num).toDouble()
          : 0,
      warnings: _parseBilingualWarnings(rawWarnings),
      diagnostics: rawDiagnostics is Map
          ? Map<String, dynamic>.from(rawDiagnostics)
          : const {},
      algorithmVersion: json['algorithm_version'] is String
          ? json['algorithm_version'] as String
          : null,
      nameZh: _nonEmptyString(json['name_zh']),
      nameEn: _nonEmptyString(json['name_en']),
    );
  }
}

String? _nonEmptyString(dynamic value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
