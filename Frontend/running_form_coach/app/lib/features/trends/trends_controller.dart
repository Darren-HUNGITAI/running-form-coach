import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../data/mock/metric_defs_mock.dart';
import '../../data/mock/sessions_mock.dart';
import '../../data/models/metric_def.dart';
import '../../data/models/session.dart';
import '../../data/services/api_client.dart';
import 'trends_analytics.dart';

enum TrendsTab { side, posterior }

/// the interface: `var historyTab = 'side'`.
final trendsTabProvider = StateProvider<TrendsTab>((ref) => TrendsTab.side);

/// the interface: `var historySideSub = 'right'`.
final trendsSideSubIsLeftProvider = StateProvider<bool>((ref) => false);

class TrendMetricTrend {
  const TrendMetricTrend({
    required this.def,
    required this.values,
    required this.sessions,
    required this.status,
    required this.currentValueAvailable,
    required this.detail,
    this.summary,
  });

  final MetricDef def;
  final List<num> values;
  final List<Session> sessions;
  final MetricStatus status;
  final bool currentValueAvailable;
  final SessionMetric? detail;
  final TrendMetricSummary? summary;

  int get sampleCount => summary?.sampleCount ?? values.length;

  String title(AppLocale locale) => resolveMetricTitle(def, detail, locale);

  String get firstDateLabel => _dateLabel(isFirst: true);
  String get lastDateLabel => _dateLabel(isFirst: false);

  String _dateLabel({required bool isFirst}) {
    final points = summary?.points ?? const <TrendSummaryPoint>[];
    if (points.isNotEmpty) {
      final point = isFirst ? points.first : points.last;
      final timestamp = point.recordedAt;
      if (timestamp != null) {
        final local = timestamp.toLocal();
        return '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}';
      }
    }
    if (sessions.isEmpty) return '—';
    return isFirst ? sessions.first.date : sessions.last.date;
  }

  String displayAverage({required String insufficientLabel}) {
    final value = summary?.averageValue;
    if (value == null) return insufficientLabel;
    if (def.unit == '%') return '${(value * 100).toStringAsFixed(1)}%';
    if (def.key == 'cadence') return '${value.round()} spm';
    if (def.unit == '°') return '${value.toStringAsFixed(1)}°';
    return '${value.toStringAsFixed(1)}${def.unit}';
  }

  String interpretation(AppLocale locale, {required String unavailableLabel}) {
    final summary = this.summary;
    if (summary == null) return unavailableLabel;
    final fullInterpretation = locale == AppLocale.zh
        ? summary.interpretationTextZh
        : summary.interpretationTextEn;
    final assessment = locale == AppLocale.zh
        ? summary.assessmentTextZh
        : summary.assessmentTextEn;
    final reference = locale == AppLocale.zh
        ? summary.referenceTextZh
        : summary.referenceTextEn;
    if (reference == null) return unavailableLabel;
    if (fullInterpretation != null) {
      return '$fullInterpretation $reference';
    }
    if (assessment == null) return unavailableLabel;
    final params = {'assessment': assessment, 'reference': reference};
    if (!summary.isAvailable) {
      return I18nStrings.format(
        locale,
        'trend.interpretationUnavailable',
        params,
      );
    }
    final average = displayAverage(insufficientLabel: unavailableLabel);
    return I18nStrings.format(locale, 'trend.interpretationAvailable', {
      ...params,
      'value': average,
    });
  }

  String? advice(AppLocale locale) {
    final summary = this.summary;
    if (summary == null) return null;
    return locale == AppLocale.zh ? summary.adviceTextZh : summary.adviceTextEn;
  }
}

TrendMetricTrend trendMetricFromSideSummary(
  MetricDef def,
  TrendMetricSummary summary,
) {
  return TrendMetricTrend(
    def: def,
    values: summary.points.map((point) => point.value).toList(growable: false),
    sessions: const [],
    status: summary.isAvailable
        ? MetricStatus.measured
        : MetricStatus.insufficientData,
    currentValueAvailable: summary.isAvailable,
    detail: null,
    summary: summary,
  );
}

TrendMetricTrend trendMetricFromPosteriorSummary(
  MetricDef def,
  TrendMetricSummary summary,
) {
  final status = switch (summary.assessment) {
    'low' => MetricStatus.good,
    'moderate' => MetricStatus.moderate,
    'high' => MetricStatus.slightlyHigh,
    _ => MetricStatus.insufficientData,
  };
  return TrendMetricTrend(
    def: def,
    values: summary.points.map((point) => point.value).toList(growable: false),
    sessions: const [],
    status: summary.isAvailable ? status : MetricStatus.insufficientData,
    currentValueAvailable: summary.isAvailable,
    detail: null,
    summary: summary,
  );
}

/// Implements the interface's `renderHistoryTrends()` (script section, ~line
/// 2287) — everything the Trends screen needs, derived from the current
/// tab/sub-filter + session history.
class TrendsData {
  const TrendsData({
    required this.sessions,
    required this.scoreSessions,
    required this.scores,
    required this.metrics,
  });

  final List<Session> sessions;
  final List<Session> scoreSessions;
  final List<num> scores;
  final List<TrendMetricTrend> metrics;

  bool get isEmpty =>
      sessions.isEmpty && metrics.every((metric) => metric.values.isEmpty);
}

final trendsDataProvider = Provider<TrendsData>((ref) {
  final tab = ref.watch(trendsTabProvider);
  final isLeft = ref.watch(trendsSideSubIsLeftProvider);
  final allSessions = ref.watch(sessionHistoryProvider);
  final isPosterior = tab == TrendsTab.posterior;
  final facing = isLeft ? 'left' : 'right';
  final trendSummary = isPosterior
      ? ref.watch(posteriorViewTrendSummaryProvider).valueOrNull
      : ref.watch(sideViewTrendSummaryProvider(facing)).valueOrNull;

  final sessions = sessionsForDirection(
    allSessions,
    isPosterior: isPosterior,
    isLeft: isLeft,
  );
  if (sessions.isEmpty && trendSummary == null) {
    return const TrendsData(
      sessions: [],
      scoreSessions: [],
      scores: [],
      metrics: [],
    );
  }

  String? latestFormScoreVersion;
  for (final session in sessions.reversed) {
    if (session.formScore?.algorithmVersion case final version?) {
      latestFormScoreVersion = version;
      break;
    }
  }
  final scoreSessions = sessions
      .where(
        (session) =>
            session.trendScore != null &&
            (latestFormScoreVersion == null
                ? session.formScore == null
                : session.formScore?.algorithmVersion ==
                      latestFormScoreVersion),
      )
      .toList(growable: false);
  final scores = scoreSessions
      .map((s) => s.trendScore)
      .whereType<num>()
      .toList(growable: false);
  final defs = isPosterior ? posteriorMetricDefs : sideMetricDefs;
  final metrics = trendSummary == null
      ? const <TrendMetricTrend>[]
      : [
          for (final def in defs)
            if (isPosterior)
              trendMetricFromPosteriorSummary(
                def,
                trendSummary.metrics[def.titleZh] ??
                    TrendMetricSummary.fromJson(const {}),
              )
            else
              trendMetricFromSideSummary(
                def,
                trendSummary.metrics[def.titleZh] ??
                    TrendMetricSummary.fromJson(const {}),
              ),
        ];

  return TrendsData(
    sessions: sessions,
    scoreSessions: scoreSessions,
    scores: scores,
    metrics: metrics,
  );
});

final sideViewTrendSummaryProvider =
    FutureProvider.family<TrendSummaryApiResult, String>((ref, facing) {
      return ref.read(apiClientProvider).fetchSideTrends(facing: facing);
    });

final posteriorViewTrendSummaryProvider = FutureProvider<TrendSummaryApiResult>(
  (ref) {
    return ref.read(apiClientProvider).fetchPosteriorTrends();
  },
);

/// Which metric's trend detail sheet is open, if any (index into
/// [TrendsData.metrics]). the interface: `openTrendMetricDetail`/`closeTrendMetricDetail`.
final trendsOpenMetricIndexProvider = StateProvider<int?>((ref) => null);
