import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:running_form_coach/core/i18n/locale_provider.dart';
import 'package:running_form_coach/core/theme/theme.dart';
import 'package:running_form_coach/data/mock/metric_defs_mock.dart';
import 'package:running_form_coach/data/services/api_client.dart';
import 'package:running_form_coach/features/trends/trends_controller.dart';
import 'package:running_form_coach/features/trends/widgets/trend_metric_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('side trend sheet shows average sample count and assessment', (
    tester,
  ) async {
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
        {'history_id': 1, 'recorded_at': '2026-08-01T10:00:00Z', 'value': 41.5},
        {'history_id': 2, 'recorded_at': '2026-08-02T10:00:00Z', 'value': 43.0},
      ],
    });
    final trend = trendMetricFromSideSummary(sideMetricDefs[0], summary);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localeProvider.overrideWith((ref) => AppLocale.zh),
          trendsOpenMetricIndexProvider.overrideWith((ref) => 0),
          trendsDataProvider.overrideWithValue(
            TrendsData(
              sessions: const [],
              scoreSessions: const [],
              scores: const [],
              metrics: [trend],
            ),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const Scaffold(body: TrendMetricSheet()),
        ),
      ),
    );

    expect(find.text('平均值（2 筆）'), findsOneWidget);
    expect(find.text('42.3°'), findsOneWidget);
    expect(find.text('平均為42.3°，位於參考範圍。參考35–55°。'), findsOneWidget);
  });

  testWidgets(
    'posterior trend sheet shows backend average interpretation and advice',
    (tester) async {
      final summary = TrendMetricSummary.fromJson({
        'status': 'ok',
        'average_value': 7 / 3,
        'average_persistence_above_attention': 0.70,
        'sample_count': 3,
        'unit': 'degree',
        'algorithm_version': '0.4.3',
        'assessment': 'moderate',
        'assessment_text_zh': '稍微偏離，建議留意',
        'assessment_text_en': 'Slightly outside; worth noting',
        'interpretation_text_zh': '平均骨盆下降為2.3°；但骨盆下降超過7.5°的跨步比例平均達70.0%，建議留意。',
        'interpretation_text_en': 'The average warrants attention.',
        'reference_text_zh': '參考左右骨盆下降差≤3°；若骨盆下降超過7.5°的跨步達70%以上，也列為留意條件。',
        'reference_text_en': 'Reference: pelvic drop difference ≤3°.',
        'advice_text_zh': '跑步時保持骨盆穩定，並維持放鬆步幅。',
        'advice_text_en': 'Keep the pelvis stable and the stride relaxed.',
        'points': [
          {
            'history_id': 1,
            'recorded_at': '2026-08-01T10:00:00Z',
            'value': 1.0,
          },
          {
            'history_id': 2,
            'recorded_at': '2026-08-02T10:00:00Z',
            'value': 2.0,
          },
          {
            'history_id': 3,
            'recorded_at': '2026-08-03T10:00:00Z',
            'value': 4.0,
          },
        ],
      });
      final trend = trendMetricFromPosteriorSummary(
        posteriorMetricDefs[0],
        summary,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localeProvider.overrideWith((ref) => AppLocale.zh),
            trendsOpenMetricIndexProvider.overrideWith((ref) => 0),
            trendsDataProvider.overrideWithValue(
              TrendsData(
                sessions: const [],
                scoreSessions: const [],
                scores: const [],
                metrics: [trend],
              ),
            ),
          ],
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const Scaffold(body: TrendMetricSheet()),
          ),
        ),
      );

      expect(find.text('平均值（3 筆）'), findsOneWidget);
      expect(find.text('2.3°'), findsOneWidget);
      expect(
        find.text(
          '平均骨盆下降為2.3°；但骨盆下降超過7.5°的跨步比例平均達70.0%，建議留意。 '
          '參考左右骨盆下降差≤3°；若骨盆下降超過7.5°的跨步達70%以上，也列為留意條件。',
        ),
        findsOneWidget,
      );
      expect(find.text('How to improve'), findsOneWidget);
      expect(find.text('跑步時保持骨盆穩定，並維持放鬆步幅。'), findsOneWidget);
    },
  );

  testWidgets(
    'posterior advice card distinguishes priority and insufficient states',
    (tester) async {
      Future<void> pumpSummary(TrendMetricSummary summary) async {
        final trend = trendMetricFromPosteriorSummary(
          posteriorMetricDefs[0],
          summary,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localeProvider.overrideWith((ref) => AppLocale.zh),
              trendsOpenMetricIndexProvider.overrideWith((ref) => 0),
              trendsDataProvider.overrideWithValue(
                TrendsData(
                  sessions: const [],
                  scoreSessions: const [],
                  scores: const [],
                  metrics: [trend],
                ),
              ),
            ],
            child: MaterialApp(
              theme: buildAppTheme(Brightness.light),
              home: const Scaffold(body: TrendMetricSheet()),
            ),
          ),
        );
      }

      await pumpSummary(
        TrendMetricSummary.fromJson({
          'status': 'ok',
          'average_value': 4.0,
          'sample_count': 1,
          'unit': 'degree',
          'algorithm_version': '0.4.3',
          'assessment': 'high',
          'interpretation_text_zh': '平均骨盆下降為4.0°，建議特別留意。',
          'reference_text_zh': '參考左右骨盆下降差≤3°。',
          'advice_text_zh': '兩項條件皆成立，建議特別留意後續量測。',
          'points': [
            {
              'history_id': 1,
              'recorded_at': '2026-08-03T10:00:00Z',
              'value': 4.0,
            },
          ],
        }),
      );

      expect(find.text('優先檢視'), findsOneWidget);
      expect(find.text('兩項條件皆成立，建議特別留意後續量測。'), findsOneWidget);

      await pumpSummary(
        TrendMetricSummary.fromJson({
          'status': 'insufficient_data',
          'average_value': null,
          'sample_count': 0,
          'unit': 'degree',
          'algorithm_version': '0.4.3',
          'assessment': null,
          'interpretation_text_zh': '資料不足，無法判定。',
          'reference_text_zh': '參考左右骨盆下降差≤3°。',
          'advice_text_zh': '請重新錄製後方視角影片。',
          'points': const [],
        }),
      );

      expect(find.text('資料不足'), findsWidgets);
      expect(find.text('請重新錄製後方視角影片。'), findsOneWidget);
      expect(find.text('How to improve'), findsNothing);
    },
  );
}
