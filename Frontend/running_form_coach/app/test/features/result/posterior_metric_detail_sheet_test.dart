import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:running_form_coach/core/i18n/locale_provider.dart';
import 'package:running_form_coach/core/theme/theme.dart';
import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/features/result/result_controller.dart';
import 'package:running_form_coach/features/result/widgets/metric_detail_sheet.dart';
import 'package:running_form_coach/shared/navigation/result_params_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('rear detail card localizes the result interpretation', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = _posteriorSession();

    await _pumpDetailSheet(tester, session, AppLocale.zh);

    expect(find.text('本次量測判定'), findsOneWidget);
    expect(
      find.text(
        '本次為8.1°，偏離較多，建議特別留意。'
        '參考左右骨盆下降差≤3°；若骨盆下降超過7.5°的跨步達70%以上，'
        '也列為留意條件。任一條件成立為留意區間；兩項皆成立為特別留意區間。',
      ),
      findsOneWidget,
    );

    await _pumpDetailSheet(tester, session, AppLocale.en);

    expect(find.text('RESULT INTERPRETATION'), findsOneWidget);
    expect(
      find.text(
        'This result is 8.1°. Further outside; pay closer attention. '
        'Reference: left-right pelvic drop difference ≤3°. '
        'Pelvic drop exceeding 7.5° in at least 70% of strides also counts '
        'as an attention condition. One condition met indicates the attention '
        'range; both conditions met indicate the closer-attention range.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('rear detail card keeps insufficient data unavailable', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await _pumpDetailSheet(
      tester,
      _insufficientPosteriorSession(),
      AppLocale.zh,
    );

    expect(find.text('資料不足'), findsOneWidget);
    expect(find.text('0°'), findsNothing);
    expect(
      find.text(
        '資料不足，無法判定。'
        '參考左右骨盆下降差≤3°；若骨盆下降超過7.5°的跨步達70%以上，'
        '也列為留意條件。任一條件成立為留意區間；兩項皆成立為特別留意區間。',
      ),
      findsOneWidget,
    );
  });
}

Future<void> _pumpDetailSheet(
  WidgetTester tester,
  Session session,
  AppLocale locale,
) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        localeProvider.overrideWith((ref) => locale),
        resultParamsProvider.overrideWith(
          (ref) => ResultParams(viewType: 'rear', sessionOverride: session),
        ),
        resultOpenMetricIndexProvider.overrideWith((ref) => 0),
      ],
      child: MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: const Scaffold(body: MetricDetailSheet()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Session _posteriorSession() {
  final pelvic = SessionMetric.fromApi({
    'status': 'warning',
    'value': 8.1,
    'unit': 'degree',
    'confidence': 0.87,
    'warnings': <String>[],
    'diagnostics': <String, dynamic>{},
  });
  final trunk = SessionMetric.fromApi({
    'status': 'warning',
    'value': 0.117,
    'unit': 'normalized_score',
    'confidence': 0.9,
    'warnings': <String>[],
    'diagnostics': <String, dynamic>{},
  });
  final formScore = SessionFormScore.fromApi({
    'status': 'ok',
    'value': 40.0,
    'score_coverage': 100,
    'warnings': <String>[],
    'components': {
      '骨盆傾斜': {
        'status': 'ok',
        'assessment': 'high',
        'score': 40,
        'weight': 0.60,
        'assessment_text_zh': '偏離較多，建議特別留意',
        'assessment_text_en': 'Further outside; pay closer attention',
        'reference_text_zh':
            '參考左右骨盆下降差≤3°；若骨盆下降超過7.5°的跨步達70%以上，'
            '也列為留意條件。任一條件成立為留意區間；兩項皆成立為特別留意區間。',
        'reference_text_en':
            'Reference: left-right pelvic drop difference ≤3°. '
            'Pelvic drop exceeding 7.5° in at least 70% of strides also counts '
            'as an attention condition. One condition met indicates the attention '
            'range; both conditions met indicate the closer-attention range.',
      },
      '軀幹旋轉': {
        'status': 'ok',
        'assessment': 'moderate',
        'score': 70,
        'weight': 0.40,
        'assessment_text_zh': '稍微偏離，建議留意',
        'assessment_text_en':
            'Slightly outside the reference range; worth noting',
        'reference_text_zh': '參考<8%；8–<15%為留意區間；≥15%為特別留意區間。',
        'reference_text_en':
            'Reference: <8%; note: 8–<15%; closer attention: ≥15%.',
      },
    },
  });

  return Session(
    viewType: 'rear',
    date: '2026/08/03',
    time: '12:00',
    daysAgo: 0,
    score: 40,
    metrics: {'pelvicTilt': 8.1, 'trunkRotation': 0.117},
    metricDetails: {'pelvicTilt': pelvic, 'trunkRotation': trunk},
    formScore: formScore,
  );
}

Session _insufficientPosteriorSession() {
  final pelvic = SessionMetric.fromApi({
    'status': 'insufficient_data',
    'value': null,
    'unit': 'degree',
    'confidence': 0.0,
    'warnings': <String>[],
    'diagnostics': <String, dynamic>{},
  });
  final formScore = SessionFormScore.fromApi({
    'status': 'insufficient_data',
    'value': null,
    'score_coverage': 0,
    'warnings': <String>[],
    'components': {
      '骨盆傾斜': {
        'status': 'insufficient_data',
        'assessment': null,
        'score': null,
        'weight': 0.60,
        'assessment_text_zh': '資料不足，無法判定',
        'assessment_text_en': 'Insufficient data to assess',
        'reference_text_zh':
            '參考左右骨盆下降差≤3°；若骨盆下降超過7.5°的跨步達70%以上，'
            '也列為留意條件。任一條件成立為留意區間；兩項皆成立為特別留意區間。',
        'reference_text_en':
            'Reference: left-right pelvic drop difference ≤3°. '
            'Pelvic drop exceeding 7.5° in at least 70% of strides also counts '
            'as an attention condition. One condition met indicates the attention '
            'range; both conditions met indicate the closer-attention range.',
      },
    },
  });

  return Session(
    viewType: 'rear',
    date: '2026/08/03',
    time: '12:00',
    daysAgo: 0,
    score: null,
    metrics: const {},
    metricDetails: {'pelvicTilt': pelvic},
    formScore: formScore,
  );
}
