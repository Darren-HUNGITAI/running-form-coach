import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/features/analyzing/analyzing_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('posterior pelvic tilt API name maps to the canonical session key', () {
    final session = sessionFromAnalysisResult('rear', {
      '骨盆傾斜': {
        'status': 'normal',
        'value': 1.12,
        'unit': 'degree',
        'confidence': 0.9,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{'sample_count': 24},
        'algorithm_version': '0.4.2',
      },
    }, now: DateTime(2026, 7, 31));

    expect(session.metrics['pelvicTilt'], 1.12);
    expect(
      session.metricDetails['pelvicTilt']!.status,
      SessionMetricStatus.normal,
    );
    expect(session.metricDetails['pelvicTilt']!.algorithmVersion, '0.4.2');
  });
}
