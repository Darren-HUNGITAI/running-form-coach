import 'dart:typed_data';

import 'package:running_form_coach/data/services/api_client.dart';
import 'package:running_form_coach/data/models/camera_direction.dart';
import 'package:running_form_coach/features/analyzing/analyzing_controller.dart';
import 'package:running_form_coach/shared/navigation/result_params_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'resolved Auto Detect response replaces Auto with the concrete direction',
    () async {
      final api = _CaptureViewApi([
        const AnalysisApiResult(
          status: 'completed',
          id: 1,
          view: 'side',
          viewType: 'side_left',
          direction: 'Side View — Left',
          metrics: <String, dynamic>{},
          reportZh: '中文報告',
          reportEn: 'English report',
        ),
      ]);
      final container = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(api)],
      );
      addTearDown(() {
        container.dispose();
        api.dispose();
      });
      container.read(resultParamsProvider.notifier).state = ResultParams(
        captureViewMode: CaptureViewMode.auto,
        videoBytes: Uint8List.fromList([1, 2, 3]),
        trimStartSeconds: 4,
        trimEndSeconds: 18,
      );

      await container.read(analyzingControllerProvider.notifier).start();

      expect(api.requests.single.view, 'auto');
      expect(api.requests.single.facing, isNull);
      final params = container.read(resultParamsProvider);
      expect(params.viewType, 'side_left');
      expect(params.captureViewMode, CaptureViewMode.sideLeft);
      expect(params.sessionOverride?.viewType, 'side_left');
    },
  );

  test(
    'indeterminate Auto pauses until a concrete view resubmits the same trim',
    () async {
      final bytes = Uint8List.fromList([4, 5, 6]);
      final api = _CaptureViewApi([
        const AnalysisApiResult(status: 'needs_view_selection'),
        const AnalysisApiResult(
          status: 'completed',
          id: 2,
          view: 'side',
          viewType: 'side_left',
          direction: 'Side View — Left',
          metrics: <String, dynamic>{},
          reportZh: '中文報告',
          reportEn: 'English report',
        ),
      ]);
      final container = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(api)],
      );
      addTearDown(() {
        container.dispose();
        api.dispose();
      });
      container.read(resultParamsProvider.notifier).state = ResultParams(
        captureViewMode: CaptureViewMode.auto,
        videoBytes: bytes,
        trimStartSeconds: 4,
        trimEndSeconds: 18,
      );

      await container.read(analyzingControllerProvider.notifier).start();

      expect(
        container.read(analyzingControllerProvider).requiresViewSelection,
        isTrue,
      );
      expect(container.read(resultParamsProvider).sessionOverride, isNull);

      await container
          .read(analyzingControllerProvider.notifier)
          .selectCaptureView(CaptureViewMode.sideLeft);

      expect(api.requests, hasLength(2));
      expect(api.requests.last.view, 'side');
      expect(api.requests.last.facing, 'left');
      expect(api.requests.last.videoBytes, same(bytes));
      expect(api.requests.last.trimStartSeconds, 4);
      expect(api.requests.last.trimEndSeconds, 18);
      final params = container.read(resultParamsProvider);
      expect(params.viewType, 'side_left');
      expect(params.captureViewMode, CaptureViewMode.sideLeft);
      expect(params.sessionOverride?.viewType, 'side_left');
    },
  );
}

class _CaptureViewApi extends ApiClient {
  _CaptureViewApi(this.results);

  final List<AnalysisApiResult> results;
  final List<_AnalyzeRequest> requests = [];

  @override
  Future<AnalysisApiResult> analyze({
    required String? videoPath,
    Uint8List? videoBytes,
    required String view,
    String? facing,
    required double trimStartSeconds,
    required double trimEndSeconds,
  }) async {
    requests.add(
      _AnalyzeRequest(
        videoBytes: videoBytes,
        view: view,
        facing: facing,
        trimStartSeconds: trimStartSeconds,
        trimEndSeconds: trimEndSeconds,
      ),
    );
    return results[requests.length - 1];
  }
}

class _AnalyzeRequest {
  const _AnalyzeRequest({
    required this.videoBytes,
    required this.view,
    required this.facing,
    required this.trimStartSeconds,
    required this.trimEndSeconds,
  });

  final Uint8List? videoBytes;
  final String view;
  final String? facing;
  final double trimStartSeconds;
  final double trimEndSeconds;
}
