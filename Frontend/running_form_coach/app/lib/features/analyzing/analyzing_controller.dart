import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mappers/session_api_mapper.dart';
import '../../data/models/analysis_video.dart';
import '../../data/models/report_source.dart';
import '../../data/models/camera_direction.dart';
import '../../data/models/session.dart';
import '../../data/services/api_client.dart';
import '../../shared/navigation/result_params_provider.dart';

class AnalyzingState {
  const AnalyzingState({
    this.progress = 0,
    this.complete = false,
    this.requiresViewSelection = false,
    this.error,
  });

  final int progress;
  final bool complete;
  final bool requiresViewSelection;
  final ApiException? error;
  bool get isLoading => error == null && !complete && !requiresViewSelection;
  int get currentStepIndex => complete ? 4 : (progress ~/ 25).clamp(0, 3);

  AnalyzingState copyWith({
    int? progress,
    bool? complete,
    bool? requiresViewSelection,
    Object? error = _unset,
  }) {
    return AnalyzingState(
      progress: progress ?? this.progress,
      complete: complete ?? this.complete,
      requiresViewSelection:
          requiresViewSelection ?? this.requiresViewSelection,
      error: identical(error, _unset) ? this.error : error as ApiException?,
    );
  }
}

const _unset = Object();

class AnalyzingController extends StateNotifier<AnalyzingState> {
  AnalyzingController(this._ref) : super(const AnalyzingState());

  final Ref _ref;
  Timer? _timer;
  bool _requestActive = false;

  Future<void> start() async {
    if (_requestActive) return;
    final params = _ref.read(resultParamsProvider);
    final videoPath = params.videoPath;
    final videoBytes = params.videoBytes;
    if (videoPath == null && videoBytes == null) {
      state = const AnalyzingState(
        error: ApiException('analysis_video_missing'),
      );
      return;
    }

    _requestActive = true;
    state = const AnalyzingState(progress: 5);
    _startProgressAnimation();
    try {
      final viewMode = params.captureViewMode;
      final result = await _ref
          .read(apiClientProvider)
          .analyze(
            videoPath: videoPath,
            videoBytes: videoBytes,
            view: viewMode.backendView,
            facing: viewMode.facing,
            trimStartSeconds: params.trimStartSeconds ?? 0,
            trimEndSeconds: params.trimEndSeconds ?? 30,
          );
      _timer?.cancel();
      if (result.requiresViewSelection) {
        state = AnalyzingState(
          progress: state.progress,
          requiresViewSelection: true,
        );
        return;
      }
      final resolvedViewMode = captureViewModeFromViewType(result.viewType);
      _ref.read(resultParamsProvider.notifier).state = params.copyWith(
        viewType: result.viewType,
        captureViewMode: resolvedViewMode,
        sessionOverride: sessionFromAnalysisResult(
          result.viewType!,
          result.metrics,
          historyId: result.id,
          now: result.createdAt,
          analysisVideo: result.analysisVideo,
          reportZh: result.reportZh,
          reportEn: result.reportEn,
          reportSource: result.reportSource,
          reportFallbackReason: result.reportFallbackReason,
        ),
      );
      state = const AnalyzingState(progress: 100, complete: true);
    } on ApiException catch (error) {
      _timer?.cancel();
      state = AnalyzingState(progress: state.progress, error: error);
    } catch (_) {
      _timer?.cancel();
      state = AnalyzingState(
        progress: state.progress,
        error: const ApiException('analysis_failed'),
      );
    } finally {
      _requestActive = false;
    }
  }

  void _startProgressAnimation() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 700), (_) {
      if (state.progress >= 85 || !state.isLoading) return;
      state = state.copyWith(progress: state.progress + 3);
    });
  }

  void cancel() {
    _timer?.cancel();
  }

  Future<void> selectCaptureView(CaptureViewMode viewMode) async {
    if (viewMode == CaptureViewMode.auto) return;
    final params = _ref.read(resultParamsProvider);
    _ref.read(resultParamsProvider.notifier).state = params.copyWith(
      captureViewMode: viewMode,
    );
    await start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final analyzingControllerProvider =
    StateNotifierProvider<AnalyzingController, AnalyzingState>(
      (ref) => AnalyzingController(ref),
    );

Session sessionFromAnalysisResult(
  String viewType,
  Map<String, dynamic> metrics, {
  DateTime? now,
  int? historyId,
  AnalysisVideoMetadata analysisVideo = const AnalysisVideoMetadata(),
  String reportZh = '',
  String reportEn = '',
  ReportSource reportSource = ReportSource.unknown,
  String? reportFallbackReason,
}) {
  final timestamp = now ?? DateTime.now();
  return sessionFromBackendMetrics(
    historyId: historyId,
    viewType: viewType,
    metrics: metrics,
    timestamp: timestamp,
    currentTime: timestamp,
    analysisVideo: analysisVideo,
    reportZh: reportZh,
    reportEn: reportEn,
    reportSource: reportSource,
    reportFallbackReason: reportFallbackReason,
  );
}
