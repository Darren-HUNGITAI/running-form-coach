import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/data/models/metric_def.dart';
import 'package:running_form_coach/data/services/api_client.dart';
import 'package:running_form_coach/features/trends/trends_analytics.dart';
import 'package:running_form_coach/features/trends/trends_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('side trend direction filter never guesses an unknown facing', () {
    const sessions = [
      Session(
        viewType: 'side_left',
        date: '2026/08/01',
        time: '10:00',
        daysAgo: 2,
        score: 90,
        metrics: {},
      ),
      Session(
        viewType: 'side_right',
        date: '2026/08/02',
        time: '10:00',
        daysAgo: 1,
        score: 80,
        metrics: {},
      ),
      Session(
        viewType: 'side_unknown',
        date: '2026/08/03',
        time: '10:00',
        daysAgo: 0,
        score: 70,
        metrics: {},
      ),
    ];

    final left = sessionsForDirection(
      sessions,
      isPosterior: false,
      isLeft: true,
    );
    final right = sessionsForDirection(
      sessions,
      isPosterior: false,
      isLeft: false,
    );

    expect(left.map((session) => session.viewType), ['side_left']);
    expect(right.map((session) => session.viewType), ['side_right']);
  });

  test(
    'posterior trends use backend summaries even without local sessions',
    () async {
      final response = TrendSummaryApiResult.fromJson({
        'status': 'ok',
        'view_type': 'rear',
        'metrics': {
          '骨盆傾斜': {
            'status': 'ok',
            'average_value': 2.3,
            'average_persistence_above_attention': 0.70,
            'sample_count': 3,
            'unit': 'degree',
            'algorithm_version': '0.4.3',
            'assessment': 'moderate',
            'assessment_text_zh': '稍微偏離，建議留意',
            'assessment_text_en': 'Slightly outside; worth noting',
            'reference_text_zh': '參考左右骨盆下降差≤3°。',
            'reference_text_en': 'Reference: pelvic drop difference ≤3°.',
            'points': [
              {
                'history_id': 1,
                'recorded_at': '2026-08-01T10:00:00Z',
                'value': 2.3,
              },
            ],
          },
        },
      });
      final container = ProviderContainer(
        overrides: [
          posteriorViewTrendSummaryProvider.overrideWith(
            (ref) async => response,
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(trendsTabProvider.notifier).state = TrendsTab.posterior;

      await container.read(posteriorViewTrendSummaryProvider.future);
      final data = container.read(trendsDataProvider);

      expect(data.sessions, isEmpty);
      expect(data.metrics, hasLength(2));
      expect(data.metrics.first.sampleCount, 3);
      expect(data.metrics.first.status, MetricStatus.moderate);
      expect(data.metrics.last.status, MetricStatus.insufficientData);
    },
  );
}
