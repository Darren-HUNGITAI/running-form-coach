import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:running_form_coach/data/mock/metric_defs_mock.dart';
import 'package:running_form_coach/data/mock/sessions_mock.dart';
import 'package:running_form_coach/data/models/metric_def.dart';
import 'package:running_form_coach/data/models/score_tier.dart';
import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/data/services/api_client.dart';
import 'package:running_form_coach/features/analyzing/analyzing_controller.dart';
import 'package:running_form_coach/features/result/result_controller.dart';
import 'package:running_form_coach/features/trends/trends_controller.dart';
import 'package:running_form_coach/shared/navigation/result_params_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rear analysis JSON preserves raw values and insufficient status', () {
    final session = sessionFromAnalysisResult('rear', {
      '骨盆傾斜': {
        'status': 'insufficient_data',
        'value': null,
        'unit': 'degree',
        'confidence': 0.2,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{'sample_count': 4},
      },
      '軀幹旋轉': {
        'status': 'warning',
        'value': 0.08,
        'unit': 'normalized_score',
        'confidence': 0.9,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{'valid_frame_ratio': 0.8},
      },
    }, now: DateTime(2026, 7, 28, 15, 30));

    expect(session.metrics.containsKey('pelvicTilt'), isFalse);
    expect(session.metrics['trunkRotation'], 0.08);
    expect(
      session.metricDetails['pelvicTilt']!.status,
      SessionMetricStatus.insufficientData,
    );
    expect(session.metricDetails['trunkRotation']!.unit, 'normalized_score');
  });

  test('rear result displays trunk rotation with one decimal place', () {
    final session = sessionFromAnalysisResult('rear', {
      '軀幹旋轉': {
        'status': 'normal',
        'value': 0.0108,
        'unit': 'normalized_score',
        'confidence': 0.9,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{},
      },
    });
    final detail = session.metricDetails['trunkRotation']!;
    final metric = MetricResult(
      def: posteriorMetricDefs[1],
      value: session.metrics['trunkRotation'],
      status: metricStatusFromSessionMetric(detail),
      referenceText: posteriorMetricDefs[1].range,
      detail: detail,
    );

    expect(metric.displayValue(), '1.0%');
  });

  test('rear result displays pelvic tilt with one decimal place', () {
    final session = sessionFromAnalysisResult('rear', {
      '骨盆傾斜': {
        'status': 'normal',
        'value': 0.63,
        'unit': 'degree',
        'confidence': 0.9,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{},
      },
    });
    final detail = session.metricDetails['pelvicTilt']!;
    final metric = MetricResult(
      def: posteriorMetricDefs[0],
      value: session.metrics['pelvicTilt'],
      status: metricStatusFromSessionMetric(detail),
      referenceText: posteriorMetricDefs[0].range,
      detail: detail,
    );

    expect(metric.displayValue(), '0.6°');
  });

  test('rear analysis maps backend form score but hides score coverage', () {
    final session = sessionFromAnalysisResult('rear', {
      'form_score': {
        'status': 'ok',
        'value': 88.0,
        'unit': 'score',
        'score_coverage': 100,
        'algorithm_version': 'posterior-view-form-score-mvp-v0.1',
        'warnings': <String>[],
      },
    }, now: DateTime(2026, 8, 1, 15, 30));

    expect(session.score, 88);
    expect(session.formScore!.value, 88.0);
    expect(session.formScore!.scoreCoverage, 100);
    expect(session.shouldDisplayScoreCoverage, isFalse);
  });

  test('rear score trend keeps only the latest rear algorithm version', () {
    Session scored(String viewType, double value, String version) =>
        sessionFromAnalysisResult(viewType, {
          'form_score': {
            'status': 'ok',
            'value': value,
            'unit': 'score',
            'score_coverage': 100,
            'algorithm_version': version,
            'warnings': <String>[],
          },
        });

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final history = container.read(sessionHistoryProvider.notifier);
    history.addSession(
      scored('rear', 70.0, 'posterior-view-form-score-mvp-v0.0'),
    );
    history.addSession(
      scored('side_right', 99.0, 'side-view-form-score-mvp-v0.1'),
    );
    history.addSession(
      scored('rear', 88.0, 'posterior-view-form-score-mvp-v0.1'),
    );
    container.read(trendsTabProvider.notifier).state = TrendsTab.posterior;

    final trends = container.read(trendsDataProvider);

    expect(trends.scores, <num>[88.0]);
    expect(trends.scoreSessions, hasLength(1));
    expect(
      trends.scoreSessions.single.formScore!.algorithmVersion,
      'posterior-view-form-score-mvp-v0.1',
    );
  });

  test('legacy rear score without a form-score version stays unavailable', () {
    const session = Session(
      viewType: 'rear',
      date: '2026/07/01',
      time: '10:00',
      daysAgo: 31,
      score: 76,
      metrics: <String, num>{},
    );

    expect(session.displayScore, isNull);
    expect(session.trendScore, isNull);
    expect(getSessionScoreTier(session).labelKey, 'result.notScored');
  });

  test('legacy values without backend assessment remain measurement only', () {
    const session = Session(
      viewType: 'rear',
      date: '2026/08/04',
      time: '10:00',
      daysAgo: 0,
      score: null,
      metrics: {'pelvicTilt': 99, 'trunkRotation': 0.99},
    );
    final container = ProviderContainer(
      overrides: [
        resultParamsProvider.overrideWith(
          (ref) => const ResultParams(sessionOverride: session),
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(resultDataProvider);

    expect(
      result.metrics.map((metric) => metric.status),
      everyElement(MetricStatus.measured),
    );
  });

  test(
    'side analysis maps the backend form score and rounds only for display',
    () {
      Map<String, dynamic> measured(num value, String unit) => {
        'status': 'ok',
        'value': value,
        'unit': unit,
        'confidence': 0.9,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{},
        'algorithm_version': 'side-view-metrics-v1.0.0',
      };
      final session = sessionFromAnalysisResult('side_right', {
        '膝關節屈曲度': measured(47.5, 'degree'),
        '軀幹前傾角度': measured(8.4, 'degree'),
        '步頻': measured(171.2, 'spm'),
        '垂直振幅': measured(0.083, 'normalized_score'),
        'form_score': {
          'status': 'ok',
          'value': 86.5,
          'unit': 'score',
          'score_coverage': 100,
          'algorithm_version': 'side-view-form-score-mvp-v0.1',
          'warnings': <String>[],
        },
      }, now: DateTime(2026, 7, 28, 15, 30));

      expect(session.score, 87);
      expect(session.formScore!.value, 86.5);
      expect(session.formScore!.scoreCoverage, 100);
      expect(session.metrics.keys.toSet(), {
        'kneeFlexion',
        'trunkLean',
        'cadence',
        'verticalOsc',
      });
      expect(session.metrics.containsKey('overstride'), isFalse);
      expect(session.metrics['verticalOsc'], 0.083);
      expect(
        session.metricDetails['kneeFlexion']!.status,
        SessionMetricStatus.measured,
      );
      expect(
        session.metricDetails['verticalOsc']!.algorithmVersion,
        'side-view-metrics-v1.0.0',
      );
      expect(session.metrics.containsKey('tibialIncl'), isFalse);
    },
  );

  test(
    'legacy side results project backend assessments into colors and recommendations',
    () {
      Map<String, dynamic> measured(num value, String unit) => {
        'status': 'ok',
        'value': value,
        'unit': unit,
        'confidence': 0.9,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{},
        'algorithm_version': 'side-view-metrics-v1.0.0',
      };
      Map<String, dynamic> component(String assessment) => {
        'status': 'ok',
        'assessment': assessment,
      };
      final session = sessionFromAnalysisResult('side_right', {
        sideMetricDefs[0].titleZh: measured(34.3, 'degree'),
        sideMetricDefs[1].titleZh: measured(9.7, 'degree'),
        sideMetricDefs[2].titleZh: measured(174, 'spm'),
        sideMetricDefs[3].titleZh: measured(0.366, 'normalized_score'),
        'form_score': {
          'status': 'ok',
          'value': 74.5,
          'score_coverage': 100,
          'warnings': <String>[],
          'components': {
            sideMetricDefs[0].titleZh: component('moderate'),
            sideMetricDefs[1].titleZh: component('low'),
            sideMetricDefs[2].titleZh: component('low'),
            sideMetricDefs[3].titleZh: component('high'),
          },
        },
      });
      final container = ProviderContainer(
        overrides: [
          resultParamsProvider.overrideWith(
            (ref) => ResultParams(sessionOverride: session),
          ),
        ],
      );
      addTearDown(container.dispose);

      final result = container.read(resultDataProvider);

      expect(result.metrics.map((metric) => metric.status), [
        MetricStatus.moderate,
        MetricStatus.good,
        MetricStatus.good,
        MetricStatus.slightlyHigh,
      ]);
      expect(result.improvementVideos.map((video) => video.id), [
        'knee-flexion-split-squat',
        'knee-flexion-box-squat',
        'vertical-oscillation-bent-knee-calf-raise',
        'vertical-oscillation-glute-bridge',
      ]);
    },
  );

  test('insufficient backend form score remains unavailable', () {
    final session = sessionFromAnalysisResult('side_right', {
      'form_score': {
        'status': 'insufficient_data',
        'value': null,
        'unit': 'score',
        'score_coverage': 80,
        'algorithm_version': 'side-view-form-score-mvp-v0.1',
        'warnings': <String>['coverage below 85%'],
      },
    }, now: DateTime(2026, 7, 28, 15, 30));

    expect(session.score, isNull);
    expect(session.formScore!.scoreCoverage, 80);
  });

  test('side insufficient metric remains null and never becomes zero', () {
    final session = sessionFromAnalysisResult('side_right', {
      '膝關節屈曲度': {
        'status': 'insufficient_data',
        'value': null,
        'unit': 'degree',
        'confidence': 0.2,
        'warnings': <String>['not enough stance phases'],
        'diagnostics': <String, dynamic>{},
        'algorithm_version': 'side-view-metrics-v1.0.0',
      },
    }, now: DateTime(2026, 7, 28, 15, 30));

    expect(session.metrics.containsKey('kneeFlexion'), isFalse);
    expect(
      session.metricDetails['kneeFlexion']!.status,
      SessionMetricStatus.insufficientData,
    );
  });

  test(
    'result titles prefer backend names and fall back to canonical names',
    () {
      MetricResult resultFor(MetricDef def, SessionMetric detail) =>
          MetricResult(
            def: def,
            value: detail.value,
            status: MetricStatus.measured,
            referenceText: '',
            detail: detail,
          );

      final backendNamed = SessionMetric.fromApi({
        'name_zh': '後端膝關節名稱',
        'name_en': 'Backend Knee Name',
        'status': 'ok',
        'value': 47.5,
        'unit': 'degree',
        'confidence': 0.9,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{},
      });
      final backendResult = resultFor(sideMetricDefs.first, backendNamed);

      expect(backendResult.title(AppLocale.zh), '後端膝關節名稱');
      expect(backendResult.title(AppLocale.en), 'Backend Knee Name');

      final legacy = SessionMetric.fromApi({
        'status': 'ok',
        'value': 47.5,
        'unit': 'degree',
        'confidence': 0.9,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{},
      });
      expect(
        resultFor(sideMetricDefs[0], legacy).title(AppLocale.en),
        'Knee Flexion',
      );
      expect(
        resultFor(sideMetricDefs[1], legacy).title(AppLocale.en),
        'Trunk Forward Lean Angle',
      );
      expect(
        resultFor(sideMetricDefs[2], legacy).title(AppLocale.en),
        'Cadence',
      );
      expect(
        resultFor(sideMetricDefs[3], legacy).title(AppLocale.en),
        'Vertical Oscillation',
      );
    },
  );

  test('trend titles prefer the latest backend names', () {
    final detail = SessionMetric.fromApi({
      'name_zh': '後端步頻名稱',
      'name_en': 'Backend Cadence Name',
      'status': 'ok',
      'value': 171.2,
      'unit': 'spm',
      'confidence': 0.9,
      'warnings': <String>[],
      'diagnostics': <String, dynamic>{},
    });
    final trend = TrendMetricTrend(
      def: sideMetricDefs[2],
      values: const [171.2],
      sessions: const [],
      status: MetricStatus.measured,
      currentValueAvailable: true,
      detail: detail,
    );

    expect(trend.title(AppLocale.zh), '後端步頻名稱');
    expect(trend.title(AppLocale.en), 'Backend Cadence Name');
  });

  test(
    'side trend uses backend points average sample count and assessment',
    () {
      final summary = TrendMetricSummary.fromJson({
        'status': 'ok',
        'average_value': 42.25,
        'sample_count': 2,
        'unit': 'degree',
        'algorithm_version': 'side-view-metrics-v1.0.0',
        'assessment': 'low',
        'assessment_text_zh': '位於參考範圍',
        'assessment_text_en': 'Within the reference range',
        'reference_text_zh': '參考35–55°。',
        'reference_text_en': 'Reference: 35–55°.',
        'points': [
          {
            'history_id': 1,
            'recorded_at': '2026-08-01T10:00:00Z',
            'value': 41.5,
          },
          {
            'history_id': 2,
            'recorded_at': '2026-08-02T10:00:00Z',
            'value': 43.0,
          },
        ],
      });

      final trend = trendMetricFromSideSummary(sideMetricDefs[0], summary);

      expect(trend.values, [41.5, 43.0]);
      expect(trend.sampleCount, 2);
      expect(trend.displayAverage(insufficientLabel: '資料不足'), '42.3°');
      expect(
        trend.interpretation(AppLocale.zh, unavailableLabel: '無判定資料'),
        '平均為42.3°，位於參考範圍。參考35–55°。',
      );
    },
  );

  test(
    'side result interpretation uses backend assessment and reference lines',
    () {
      final formScore = SessionFormScore.fromApi({
        'status': 'ok',
        'value': 82.0,
        'score_coverage': 100,
        'warnings': <String>[],
        'components': {
          '過度跨步': {
            'status': 'ok',
            'assessment': 'moderate',
            'score': 70,
            'weight': 0.30,
            'assessment_text_zh': '稍微偏離，建議留意',
            'assessment_text_en':
                'Slightly outside the reference range; worth noting',
            'reference_text_zh': '參考<10%；10–<20%為留意區間；≥20%為特別留意區間。',
            'reference_text_en':
                'Reference: <10%; note: 10–<20%; closer attention: ≥20%.',
          },
        },
      });
      final detail = SessionMetric.fromApi({
        'status': 'ok',
        'value': 0.117,
        'unit': 'normalized_score',
        'confidence': 0.9,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{},
      });
      final metric = MetricResult(
        def: sideMetricDefs[3],
        value: detail.value,
        status: MetricStatus.measured,
        referenceText: '',
        detail: detail,
        scoreComponent: formScore.components['過度跨步'],
      );

      expect(
        metric.interpretation(AppLocale.zh, unavailableLabel: '無判定資料'),
        '本次為11.7%，稍微偏離，建議留意。'
        '參考<10%；10–<20%為留意區間；≥20%為特別留意區間。',
      );
      expect(
        metric.interpretation(AppLocale.en, unavailableLabel: 'Unavailable'),
        'This result is 11.7%. '
        'Slightly outside the reference range; worth noting. '
        'Reference: <10%; note: 10–<20%; closer attention: ≥20%.',
      );
    },
  );
}
