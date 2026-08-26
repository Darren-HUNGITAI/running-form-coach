import 'package:running_form_coach/data/models/report_source.dart';
import 'package:running_form_coach/data/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('analysis and history results preserve the backend report origin', () {
    final analysis = AnalysisApiResult.fromJson({
      'status': 'completed',
      'view_type': 'side_left',
      'report_source': 'mixed',
      'report_fallback_reason': 'invalid_advice',
    });
    final history = HistoryApiItem.fromJson({
      'id': 1,
      'view_type': 'rear',
      'metrics': <String, dynamic>{},
      'report_zh': '中文報告',
      'report_en': 'English report',
      'report_source': 'fallback',
      'report_fallback_reason': 'llm_unavailable',
    });

    expect(analysis.reportSource, ReportSource.mixed);
    expect(analysis.reportFallbackReason, 'invalid_advice');
    expect(history.reportSource, ReportSource.fallback);
    expect(history.reportFallbackReason, 'llm_unavailable');
  });
}
