import 'dart:typed_data';

import 'package:running_form_coach/data/services/api_client.dart';
import 'package:running_form_coach/data/models/analysis_video.dart';
import 'package:running_form_coach/features/analyzing/analyzing_controller.dart';
import 'package:running_form_coach/features/result/result_controller.dart';
import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/shared/navigation/result_params_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('completed analysis keeps the visualization URL for Result', () async {
    final api = _SuccessfulAnalysisApi();
    final container = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(api)],
    );
    addTearDown(() {
      container.dispose();
      api.dispose();
    });
    container.read(resultParamsProvider.notifier).state = ResultParams(
      viewType: 'side_left',
      videoBytes: Uint8List.fromList([1, 2, 3]),
      trimStartSeconds: 5,
      trimEndSeconds: 15,
    );

    await container.read(analyzingControllerProvider.notifier).start();

    expect(container.read(analyzingControllerProvider).complete, isTrue);
    expect(
      container.read(resultParamsProvider).sessionOverride!.analysisVideoUrl,
      Uri.parse('https://api.example/api/analysis-videos/test-id'),
    );
    expect(
      container.read(resultParamsProvider).sessionOverride!.analysisVideoStatus,
      AnalysisVideoStatus.available,
    );
    expect(
      container
          .read(resultParamsProvider)
          .sessionOverride!
          .analysisVideoExpiresAt,
      DateTime.utc(2026, 8, 5, 12),
    );
  });

  test('Result data exposes the current analysis visualization URL', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(resultParamsProvider.notifier).state = ResultParams(
      viewType: 'side_left',
      sessionOverride: Session(
        viewType: 'side_left',
        date: '2026/07/31',
        time: '12:00',
        daysAgo: 0,
        score: 80,
        metrics: <String, num>{},
        analysisVideo: AnalysisVideoMetadata(
          status: AnalysisVideoStatus.available,
          url: Uri.parse('https://api.example/api/analysis-videos/test-id'),
          expiresAt: DateTime.utc(2026, 8, 5, 12),
        ),
      ),
    );

    expect(
      container.read(resultDataProvider).analysisVideoUrl,
      Uri.parse('https://api.example/api/analysis-videos/test-id'),
    );
  });
}

class _SuccessfulAnalysisApi extends ApiClient {
  @override
  Future<AnalysisApiResult> analyze({
    required String? videoPath,
    Uint8List? videoBytes,
    required String view,
    String? facing,
    required double trimStartSeconds,
    required double trimEndSeconds,
  }) async {
    return AnalysisApiResult(
      id: 1,
      view: 'side',
      viewType: 'side_left',
      metrics: <String, dynamic>{},
      reportZh: '中文報告',
      reportEn: 'English report',
      createdAt: null,
      analysisVideo: AnalysisVideoMetadata(
        status: AnalysisVideoStatus.available,
        url: Uri.parse('https://api.example/api/analysis-videos/test-id'),
        expiresAt: DateTime.utc(2026, 8, 5, 12),
      ),
    );
  }
}
