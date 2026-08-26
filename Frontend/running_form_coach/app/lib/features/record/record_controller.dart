import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../shared/settings/recording_defaults_provider.dart';
import '../../data/models/camera_direction.dart';
import '../upload/video_duration_probe.dart';
import 'record_attempt_policy.dart';

/// Implements the interface's Record screen sub-steps (`record-step-angle`,
/// `record-step-camera`, `record-step-preview`).
enum RecordSubStep { angle, camera, preview }

enum RecordOrientation { portrait, landscape }

enum RecordCameraError { unavailable, accessFailed, recordingFailed }

enum RecordAttemptNotice { tooShort }

/// Corresponds to the interface's `localStorage` key `running_form_coach_hide_record_guidelines`.
const _guidelinesHideKey = 'running_form_coach_hide_record_guidelines';

class RecordState {
  const RecordState({
    this.subStep = RecordSubStep.angle,
    this.selectedViewMode,
    this.orientation = RecordOrientation.portrait,
    this.isRecording = false,
    this.recordSeconds = 0,
    this.cameraReady = false,
    this.cameraError,
    this.attemptNotice,
    this.recordedVideoPath,
    this.saved = false,
    this.showGuidelinesModal = false,
    this.dontShowGuidelinesChecked = false,
  });

  final RecordSubStep subStep;
  final CaptureViewMode? selectedViewMode;
  final RecordOrientation orientation;
  final bool isRecording;
  final int recordSeconds;
  final bool cameraReady;
  final RecordCameraError? cameraError;
  final RecordAttemptNotice? attemptNotice;
  final String? recordedVideoPath;
  final bool saved;
  final bool showGuidelinesModal;
  final bool dontShowGuidelinesChecked;

  String get timerText {
    final m = (recordSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (recordSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  RecordState copyWith({
    RecordSubStep? subStep,
    CaptureViewMode? selectedViewMode,
    RecordOrientation? orientation,
    bool? isRecording,
    int? recordSeconds,
    bool? cameraReady,
    Object? cameraError = _unset,
    Object? attemptNotice = _unset,
    Object? recordedVideoPath = _unset,
    bool? saved,
    bool? showGuidelinesModal,
    bool? dontShowGuidelinesChecked,
  }) {
    return RecordState(
      subStep: subStep ?? this.subStep,
      selectedViewMode: selectedViewMode ?? this.selectedViewMode,
      orientation: orientation ?? this.orientation,
      isRecording: isRecording ?? this.isRecording,
      recordSeconds: recordSeconds ?? this.recordSeconds,
      cameraReady: cameraReady ?? this.cameraReady,
      cameraError: identical(cameraError, _unset)
          ? this.cameraError
          : cameraError as RecordCameraError?,
      attemptNotice: identical(attemptNotice, _unset)
          ? this.attemptNotice
          : attemptNotice as RecordAttemptNotice?,
      recordedVideoPath: identical(recordedVideoPath, _unset)
          ? this.recordedVideoPath
          : recordedVideoPath as String?,
      saved: saved ?? this.saved,
      showGuidelinesModal: showGuidelinesModal ?? this.showGuidelinesModal,
      dontShowGuidelinesChecked:
          dontShowGuidelinesChecked ?? this.dontShowGuidelinesChecked,
    );
  }
}

const _unset = Object();

/// Corresponds to the Record-screen-related functions in the interface's script
/// section: `selectDirection`, `goToCameraStep`, `toggleOrientation`,
/// `toggleRecording`, `showPreviewStep`, `retakeRecording`, `saveRecording`,
/// `showRecordGuidelines`/`closeRecordGuidelines`, `applyRecordingDefaults`.
///
/// Real-camera integration (via the `camera` package) is a deliberate scope
/// expansion beyond the initial mocked Record screen. `enableAudio: false`
/// because this is a running-form
/// video, not something that needs sound, and it avoids requiring
/// microphone permission on top of camera permission.
class RecordController extends StateNotifier<RecordState> {
  RecordController(this._ref) : super(const RecordState());

  final Ref _ref;
  CameraController? _cameraController;
  Timer? _recordTimer;
  int _cameraSession = 0;
  Future<void>? _finishingRecording;
  bool _discardAfterRecordingFinishes = false;
  RecordAttemptNotice? _discardNoticeAfterRecordingFinishes;
  bool _guidelinesAutoShownThisSession = false;

  CameraController? get cameraController => _cameraController;

  /// the interface: `applyRecordingDefaults()`, called from `showScreen()` every
  /// time the Record screen becomes active.
  Future<void> applyDefaults() async {
    await abandonRecordingFlow();
    await _ref.read(recordingDefaultsProvider.notifier).loaded;
    if (!mounted) return;
    final defaults = _ref.read(recordingDefaultsProvider);
    state = RecordState(
      subStep: RecordSubStep.angle,
      selectedViewMode: defaults.viewMode,
      orientation: defaults.ratio == '16:9'
          ? RecordOrientation.landscape
          : RecordOrientation.portrait,
    );
  }

  void selectViewMode(CaptureViewMode viewMode) {
    state = state.copyWith(selectedViewMode: viewMode);
  }

  Future<void> goToCameraStep() async {
    if (state.selectedViewMode == null) return;
    state = state.copyWith(subStep: RecordSubStep.camera);
    await _initCamera();
    if (!mounted) return;

    if (!_guidelinesAutoShownThisSession) {
      _guidelinesAutoShownThisSession = true;
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      if (prefs.getBool(_guidelinesHideKey) != true) {
        showGuidelines();
      }
    }
  }

  Future<void> _initCamera() async {
    final cameraSession = ++_cameraSession;
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (!mounted || cameraSession != _cameraSession) return;
      if (cameras.isEmpty) {
        state = state.copyWith(cameraError: RecordCameraError.unavailable);
        return;
      }
      controller = CameraController(
        cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      _cameraController = controller;
      await controller.initialize();
      if (!mounted || cameraSession != _cameraSession) return;
      state = state.copyWith(cameraReady: true, cameraError: null);
    } catch (_) {
      if (!mounted || cameraSession != _cameraSession) return;
      state = state.copyWith(cameraError: RecordCameraError.accessFailed);
    }
  }

  void showGuidelines() {
    state = state.copyWith(showGuidelinesModal: true);
  }

  Future<void> closeGuidelines() async {
    final prefs = await SharedPreferences.getInstance();
    if (state.dontShowGuidelinesChecked) {
      await prefs.setBool(_guidelinesHideKey, true);
    } else {
      await prefs.remove(_guidelinesHideKey);
    }
    state = state.copyWith(showGuidelinesModal: false);
  }

  void setDontShowGuidelinesChecked(bool value) {
    state = state.copyWith(dontShowGuidelinesChecked: value);
  }

  Future<void> backToAngleStep() async {
    await _discardRecordingAttempt();
    _disposeCamera();
    if (!mounted) return;
    state = state.copyWith(
      subStep: RecordSubStep.angle,
      isRecording: false,
      recordSeconds: 0,
      cameraReady: false,
      cameraError: null,
      attemptNotice: null,
      recordedVideoPath: null,
      saved: false,
    );
  }

  void toggleOrientation() {
    state = state.copyWith(
      orientation: state.orientation == RecordOrientation.portrait
          ? RecordOrientation.landscape
          : RecordOrientation.portrait,
    );
  }

  Future<void> toggleRecording() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    try {
      if (!state.isRecording) {
        await controller.startVideoRecording();
        state = state.copyWith(
          isRecording: true,
          recordSeconds: 0,
          cameraError: null,
          attemptNotice: null,
        );
        _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          final nextSeconds = state.recordSeconds + 1;
          state = state.copyWith(recordSeconds: nextSeconds);
          if (nextSeconds >= recordMaximumDuration.inSeconds) {
            unawaited(_finishRecording());
          }
        });
      } else {
        await _finishRecording(
          discard: state.recordSeconds < recordMinimumDuration.inSeconds,
          discardNotice: state.recordSeconds < recordMinimumDuration.inSeconds
              ? RecordAttemptNotice.tooShort
              : null,
        );
      }
    } catch (_) {
      _recordTimer?.cancel();
      state = state.copyWith(
        isRecording: false,
        cameraError: RecordCameraError.recordingFailed,
      );
    }
  }

  Future<void> _finishRecording({
    bool discard = false,
    RecordAttemptNotice? discardNotice,
  }) {
    final inProgress = _finishingRecording;
    if (inProgress != null) {
      if (discard) {
        _discardAfterRecordingFinishes = true;
        _discardNoticeAfterRecordingFinishes =
            discardNotice ?? _discardNoticeAfterRecordingFinishes;
      }
      return inProgress;
    }

    _discardAfterRecordingFinishes = discard;
    _discardNoticeAfterRecordingFinishes = discardNotice;
    final finishing = _finishRecordingImpl();
    _finishingRecording = finishing;
    return finishing.whenComplete(() => _finishingRecording = null);
  }

  Future<void> _finishRecordingImpl() async {
    final controller = _cameraController;
    if (controller == null ||
        (!state.isRecording && !controller.value.isRecordingVideo)) {
      return;
    }

    _recordTimer?.cancel();
    try {
      final file = await controller.stopVideoRecording();
      if (_discardAfterRecordingFinishes) {
        _showDiscardedAttempt(_discardNoticeAfterRecordingFinishes);
        return;
      }

      final encodedDuration = await probeVideoDuration(path: file.path);
      if (!hasMinimumRecordDuration(encodedDuration)) {
        _showDiscardedAttempt(RecordAttemptNotice.tooShort);
        return;
      }

      state = state.copyWith(
        isRecording: false,
        recordSeconds: encodedDuration.inSeconds,
        recordedVideoPath: file.path,
        subStep: RecordSubStep.preview,
        saved: false,
        cameraError: null,
        attemptNotice: null,
      );
    } catch (_) {
      if (_discardAfterRecordingFinishes) {
        _showDiscardedAttempt(_discardNoticeAfterRecordingFinishes);
        return;
      }
      state = state.copyWith(
        isRecording: false,
        recordSeconds: 0,
        cameraError: RecordCameraError.recordingFailed,
      );
    }
  }

  void _showDiscardedAttempt(RecordAttemptNotice? notice) {
    if (!mounted) return;
    state = state.copyWith(
      subStep: RecordSubStep.camera,
      isRecording: false,
      recordSeconds: 0,
      recordedVideoPath: null,
      saved: false,
      cameraError: null,
      attemptNotice: notice,
    );
  }

  Future<void> _discardRecordingAttempt({RecordAttemptNotice? notice}) async {
    final controller = _cameraController;
    if (controller == null ||
        (!state.isRecording && !controller.value.isRecordingVideo)) {
      _showDiscardedAttempt(notice);
      return;
    }
    await _finishRecording(discard: true, discardNotice: notice);
  }

  /// Discards the recording or preview when the user abandons Record. The
  /// accepted Preview -> Trim handoff intentionally does not call this method.
  Future<void> abandonRecordingFlow() async {
    await _discardRecordingAttempt();
    _disposeCamera();
    if (mounted) state = const RecordState();
  }

  /// Releases the camera after a valid clip is intentionally handed to Trim,
  /// while retaining the path in [RecordState] for the accepted workflow.
  void handoffToTrim() {
    _recordTimer?.cancel();
    _disposeCamera();
  }

  void retakeRecording() {
    state = state.copyWith(
      subStep: RecordSubStep.camera,
      isRecording: false,
      recordSeconds: 0,
      recordedVideoPath: null,
      saved: false,
      attemptNotice: null,
    );
  }

  void saveRecording() {
    // No backend yet to persist to — mirrors the interface's saveRecording(),
    // which only ever flips the button's own visual state.
    state = state.copyWith(saved: true);
  }

  void _disposeCamera() {
    _cameraSession++;
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) unawaited(controller.dispose());
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _disposeCamera();
    super.dispose();
  }
}

// Not `.autoDispose`: AppShell's IndexedStack keeps every screen mounted
// permanently (see navigation model), so this is always being watched by
// something and would never actually auto-dispose anyway.
final recordControllerProvider =
    StateNotifierProvider<RecordController, RecordState>((ref) {
      return RecordController(ref);
    });
