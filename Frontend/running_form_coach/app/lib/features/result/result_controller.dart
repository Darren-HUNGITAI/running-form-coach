import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../data/mock/metric_defs_mock.dart';
import '../../data/mock/sessions_mock.dart';
import '../../data/models/metric_def.dart';
import '../../data/models/score_tier.dart';
import '../../data/models/session.dart';
import '../../data/models/analysis_video.dart';
import '../../data/models/report_source.dart';
import '../../shared/navigation/app_shell.dart';
import '../../shared/navigation/result_params_provider.dart';
import 'improvement_videos.dart';

class MetricResult {
  const MetricResult({
    required this.def,
    required this.value,
    required this.status,
    required this.referenceText,
    this.detail,
    this.scoreComponent,
  });

  final MetricDef def;
  final num? value;
  final MetricStatus status;
  final String referenceText;
  final SessionMetric? detail;
  final SessionFormScoreComponent? scoreComponent;

  String title(AppLocale locale) => resolveMetricTitle(def, detail, locale);

  String displayValue({String insufficientLabel = '—'}) {
    if (detail != null) {
      return formatSessionMetric(
        detail!,
        def,
        insufficientLabel: insufficientLabel,
      );
    }
    if (value == null) return insufficientLabel;
    return formatMetricValue(value!, def) +
        (def.stacked ? ' ${def.unit}' : def.unit);
  }

  String interpretation(AppLocale locale, {required String unavailableLabel}) {
    final component = scoreComponent;
    if (component == null) return unavailableLabel;
    final assessment = locale == AppLocale.zh
        ? component.assessmentTextZh
        : component.assessmentTextEn;
    final reference = locale == AppLocale.zh
        ? component.referenceTextZh
        : component.referenceTextEn;
    if (assessment == null || reference == null) return unavailableLabel;
    final params = {'assessment': assessment, 'reference': reference};
    if (!component.isAvailable || value == null) {
      return I18nStrings.format(
        locale,
        'result.interpretationUnavailable',
        params,
      );
    }
    final displayedValue = displayValue(insufficientLabel: unavailableLabel);
    return I18nStrings.format(locale, 'result.interpretationAvailable', {
      ...params,
      'value': displayedValue,
    });
  }
}

/// Derived, read-only view of everything the Result screen needs — computed
/// from [resultParamsProvider] + [sessionHistoryProvider], mirroring
/// the interface's `renderResult(direction)` (script section, ~line 2051).
class ResultData {
  const ResultData({
    required this.session,
    required this.direction,
    required this.isHistorical,
    required this.returnScreen,
    required this.defs,
    required this.metrics,
    required this.tier,
    required this.suggestion,
    this.suggestionSource = ReportSource.unknown,
    required this.analysisVideo,
    this.improvementVideos = const [],
  });

  final Session session;
  final String direction;
  final bool isHistorical;
  final AppScreen returnScreen;
  final List<MetricDef> defs;
  final List<MetricResult> metrics;
  final ScoreTier tier;
  final String suggestion;
  final ReportSource suggestionSource;
  final AnalysisVideoMetadata analysisVideo;
  final List<ImprovementVideoRecommendation> improvementVideos;

  Uri? get analysisVideoUrl => analysisVideo.url;
  AnalysisVideoStatus get analysisVideoStatus => analysisVideo.status;
  DateTime? get analysisVideoExpiresAt => analysisVideo.expiresAt;

  bool get isPosterior => session.isPosterior;
  String get suggestionTitleKey => suggestionSource.usesSystemSuggestion
      ? 'result.systemSuggestion'
      : 'result.aiSuggestion';
}

final resultDataProvider = Provider<ResultData>((ref) {
  final params = ref.watch(resultParamsProvider);
  final locale = ref.watch(localeProvider);
  final sessions = ref.watch(sessionHistoryProvider);
  final requestedViewType = params.viewType ?? params.sessionOverride?.viewType;
  final session =
      params.sessionOverride ??
      findLatestSessionFor(sessions, requestedViewType);
  final isPosterior = session.isPosterior;
  final defs = isPosterior ? posteriorMetricDefs : sideMetricDefs;

  MetricStatus statusFor(MetricDef def) {
    final detail = session.metricDetail(def.key);
    if (detail != null) return metricStatusFromSessionMetric(detail);
    final value = session.metrics[def.key];
    if (value == null) return MetricStatus.insufficientData;
    return MetricStatus.measured;
  }

  final metrics = [
    for (var index = 0; index < defs.length; index++)
      MetricResult(
        def: defs[index],
        value: session.metrics[defs[index].key],
        detail: session.metricDetail(defs[index].key),
        status: statusFor(defs[index]),
        referenceText: defs[index].range,
        scoreComponent: session.formScore?.components[defs[index].titleZh],
      ),
  ];
  final improvementVideos = recommendImprovementVideos(
    isPosterior: isPosterior,
    metricStatuses: {
      for (final metric in ImprovementMetric.values)
        if (session.metricDetail(metric.key) case final detail?)
          metric: detail.status,
    },
  );

  return ResultData(
    session: session,
    direction: session.directionLabel(locale),
    isHistorical: params.isHistorical,
    returnScreen: params.returnScreen,
    defs: defs,
    metrics: metrics,
    tier: getSessionScoreTier(session),
    suggestion: session.report(locale).isNotEmpty
        ? session.report(locale)
        : I18nStrings.t(
            locale,
            isPosterior
                ? 'result.posteriorFallbackReport'
                : 'result.sideFallbackReport',
          ),
    suggestionSource: session.reportSource,
    analysisVideo: session.analysisVideo,
    improvementVideos: improvementVideos,
  );
});

/// Which metric's detail bottom sheet is open, if any (index into
/// [ResultData.metrics]). the interface: `openMetricDetail(index)`/`closeMetricDetail()`.
final resultOpenMetricIndexProvider = StateProvider<int?>((ref) => null);
