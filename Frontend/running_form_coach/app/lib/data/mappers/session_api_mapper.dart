import '../mock/metric_defs_mock.dart';
import '../models/analysis_video.dart';
import '../models/report_source.dart';
import '../models/session.dart';

Session sessionFromBackendMetrics({
  required String viewType,
  required Map<String, dynamic> metrics,
  required DateTime timestamp,
  int? historyId,
  DateTime? currentTime,
  AnalysisVideoMetadata analysisVideo = const AnalysisVideoMetadata(),
  String reportZh = '',
  String reportEn = '',
  ReportSource reportSource = ReportSource.unknown,
  String? reportFallbackReason,
}) {
  final isPosterior = viewType == 'rear';
  final rawFormScore = metrics['form_score'];
  final formScore = rawFormScore is Map
      ? SessionFormScore.fromApi(rawFormScore)
      : null;
  final metricMap = <String, num>{};
  final metricDetails = <String, SessionMetric>{};
  final defs = isPosterior ? posteriorMetricDefs : sideMetricDefs;
  for (final def in defs) {
    final raw = metrics[def.titleZh];
    final detail = raw is Map
        ? SessionMetric.fromApi(
            _withLegacySideAssessmentStatus(
              raw: raw,
              formScore: formScore,
              metricNameZh: def.titleZh,
            ),
          )
        : SessionMetric.fromApi(const {
            'status': 'insufficient_data',
            'value': null,
          });
    metricDetails[def.key] = detail;
    if (detail.hasValue) metricMap[def.key] = detail.value!;
  }
  final now = currentTime ?? DateTime.now();
  final elapsedDays = now.difference(timestamp).inDays;
  return Session(
    historyId: historyId,
    recordedAt: timestamp,
    viewType: viewType,
    date:
        '${timestamp.year}/${timestamp.month.toString().padLeft(2, '0')}/${timestamp.day.toString().padLeft(2, '0')}',
    time:
        '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}',
    daysAgo: elapsedDays < 0 ? 0 : elapsedDays,
    score: formScore?.displayValue,
    metrics: metricMap,
    metricDetails: metricDetails,
    formScore: formScore,
    analysisVideo: analysisVideo,
    reportZh: reportZh,
    reportEn: reportEn,
    reportSource: reportSource,
    reportFallbackReason: reportFallbackReason,
  );
}

Map<dynamic, dynamic> _withLegacySideAssessmentStatus({
  required Map raw,
  required SessionFormScore? formScore,
  required String metricNameZh,
}) {
  if (raw['status'] != 'ok') return raw;
  final component = formScore?.components[metricNameZh];
  final assessment = component?.isAvailable ?? false
      ? component!.assessment
      : null;
  final status = switch (assessment) {
    'low' => 'normal',
    'moderate' => 'warning',
    'high' => 'critical',
    _ => null,
  };
  return status == null ? raw : {...raw, 'status': status};
}

Session sessionFromHistoryFields({
  required int historyId,
  required String viewType,
  required Map<String, dynamic> metrics,
  required DateTime createdAt,
  DateTime? currentTime,
  AnalysisVideoMetadata analysisVideo = const AnalysisVideoMetadata(),
  String reportZh = '',
  String reportEn = '',
  ReportSource reportSource = ReportSource.unknown,
  String? reportFallbackReason,
}) {
  return sessionFromBackendMetrics(
    historyId: historyId,
    viewType: viewType,
    metrics: metrics,
    timestamp: createdAt,
    currentTime: currentTime,
    analysisVideo: analysisVideo,
    reportZh: reportZh,
    reportEn: reportEn,
    reportSource: reportSource,
    reportFallbackReason: reportFallbackReason,
  );
}
