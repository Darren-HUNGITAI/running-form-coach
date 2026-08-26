import 'package:running_form_coach/data/mock/metric_defs_mock.dart';
import 'package:running_form_coach/data/models/metric_def.dart';
import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('posterior API score stays raw while percent keeps one decimal', () {
    final reading = SessionMetric.fromApi({
      'status': 'warning',
      'value': 0.08,
      'unit': 'normalized_score',
      'confidence': 0.9,
      'warnings': [
        {
          'code': 'limited_samples',
          'text_zh': '步態週期較少。',
          'text_en': 'Few gait cycles were available.',
          'params': <String, dynamic>{},
        },
      ],
      'diagnostics': {'valid_frame_ratio': 0.8},
    });

    expect(reading.value, 0.08);
    expect(reading.status, SessionMetricStatus.warning);
    expect(reading.warnings.single.text(AppLocale.zh), '步態週期較少。');
    expect(
      reading.warnings.single.text(AppLocale.en),
      'Few gait cycles were available.',
    );
    expect(formatSessionMetric(reading, posteriorMetricDefs[1]), '8.0%');
  });

  test('insufficient posterior API data never formats as zero', () {
    final reading = SessionMetric.fromApi({
      'status': 'insufficient_data',
      'value': null,
      'unit': 'degree',
      'confidence': 0.3,
      'warnings': <String>[],
      'diagnostics': <String, dynamic>{},
    });

    expect(reading.value, isNull);
    expect(reading.status, SessionMetricStatus.insufficientData);
    expect(
      formatSessionMetric(
        reading,
        posteriorMetricDefs[0],
        insufficientLabel: '資料不足',
      ),
      '資料不足',
    );
  });

  test('pelvic API value keeps degree semantics', () {
    final reading = SessionMetric.fromApi({
      'status': 'normal',
      'value': 2.6,
      'unit': 'degree',
      'confidence': 1.0,
      'warnings': <String>[],
      'diagnostics': <String, dynamic>{},
    });

    expect(formatSessionMetric(reading, posteriorMetricDefs[0]), '2.6°');
  });

  test('posterior critical status uses priority review language', () {
    expect(
      metricStatusLabelKeyForDef(
        MetricStatus.slightlyHigh,
        posteriorMetricDefs[1],
      ),
      'status.priorityReview',
    );
  });

  test(
    'percent display does not round warning value into critical boundary',
    () {
      final reading = SessionMetric.fromApi({
        'status': 'warning',
        'value': 0.1499,
        'unit': 'normalized_score',
        'confidence': 1.0,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{},
      });

      expect(formatSessionMetric(reading, posteriorMetricDefs[1]), '14.9%');
    },
  );

  test(
    'side ok status is neutral measured and preserves algorithm version',
    () {
      final reading = SessionMetric.fromApi({
        'status': 'ok',
        'value': 0.127,
        'unit': 'normalized_score',
        'confidence': 0.88,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{
          'foot_strike_frames': [12, 34],
        },
        'algorithm_version': 'side-view-metrics-v1.0.0',
      });

      expect(reading.status, SessionMetricStatus.measured);
      expect(metricStatusFromSessionMetric(reading), MetricStatus.measured);
      expect(metricStatusLabelKey(MetricStatus.measured), 'status.measured');
      expect(formatSessionMetric(reading, sideMetricDefs[3]), '12.7%');
      expect(reading.algorithmVersion, 'side-view-metrics-v1.0.0');
    },
  );

  test(
    'normalized vertical oscillation is stored raw and displayed as percent',
    () {
      final reading = SessionMetric.fromApi({
        'status': 'ok',
        'value': 0.083,
        'unit': 'normalized_score',
        'confidence': 0.91,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{},
      });

      expect(reading.value, 0.083);
      expect(formatSessionMetric(reading, sideMetricDefs[4]), '8.3%');
    },
  );
}
