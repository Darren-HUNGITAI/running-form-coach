import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/models/camera_direction.dart';
import '../../shared/settings/recording_defaults_provider.dart';
import 'video_duration_probe.dart';

const _minVideoDuration = Duration(seconds: 10);

enum UploadDurationError { tooShort, unreadable }

enum UploadSelectionError {
  cancelled,
  noFileSelected,
  pickerUnavailable,
  unreadable,
}

class UploadState {
  const UploadState({
    this.fileName,
    this.fileSizeBytes,
    this.filePath,
    this.fileBytes,
    this.duration,
    this.durationError,
    this.selectionError,
    this.isProbingDuration = false,
    this.detectedViewMode = CaptureViewMode.auto,
    this.showDirectionOverride = false,
  });

  final String? fileName;
  final int? fileSizeBytes;
  final String? filePath;
  final Uint8List? fileBytes;
  final Duration? duration;
  final UploadDurationError? durationError;
  final UploadSelectionError? selectionError;
  final bool isProbingDuration;
  final CaptureViewMode detectedViewMode;
  final bool showDirectionOverride;

  bool get hasFile => fileName != null;
  bool get hasVideoPayload => filePath != null || fileBytes != null;
  bool get isReadyForTrim =>
      hasVideoPayload &&
      duration != null &&
      durationError == null &&
      !isProbingDuration;

  String get fileSizeText => fileSizeBytes == null
      ? '0.0 MB'
      : '${(fileSizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB';

  String get durationText {
    final d = duration ?? Duration.zero;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  UploadState copyWith({
    Object? fileName = _unset,
    Object? fileSizeBytes = _unset,
    Object? filePath = _unset,
    Object? fileBytes = _unset,
    Object? duration = _unset,
    Object? durationError = _unset,
    Object? selectionError = _unset,
    bool? isProbingDuration,
    CaptureViewMode? detectedViewMode,
    bool? showDirectionOverride,
  }) {
    return UploadState(
      fileName: identical(fileName, _unset)
          ? this.fileName
          : fileName as String?,
      fileSizeBytes: identical(fileSizeBytes, _unset)
          ? this.fileSizeBytes
          : fileSizeBytes as int?,
      filePath: identical(filePath, _unset)
          ? this.filePath
          : filePath as String?,
      fileBytes: identical(fileBytes, _unset)
          ? this.fileBytes
          : fileBytes as Uint8List?,
      duration: identical(duration, _unset)
          ? this.duration
          : duration as Duration?,
      durationError: identical(durationError, _unset)
          ? this.durationError
          : durationError as UploadDurationError?,
      selectionError: identical(selectionError, _unset)
          ? this.selectionError
          : selectionError as UploadSelectionError?,
      isProbingDuration: isProbingDuration ?? this.isProbingDuration,
      detectedViewMode: detectedViewMode ?? this.detectedViewMode,
      showDirectionOverride:
          showDirectionOverride ?? this.showDirectionOverride,
    );
  }

  UploadState withProbedDuration(Duration probedDuration) {
    if (probedDuration < _minVideoDuration) {
      return copyWith(
        duration: probedDuration,
        durationError: UploadDurationError.tooShort,
        selectionError: null,
        isProbingDuration: false,
      );
    }
    return copyWith(
      duration: probedDuration,
      durationError: null,
      selectionError: null,
      isProbingDuration: false,
    );
  }
}

const _unset = Object();

/// Implements the interface's Upload-screen functions: `handleFileSelect`,
/// `removeUploadedFile`/`resetUploadScreen`, `toggleDirectionOverride`,
/// `setUploadDirection`, `reportUploadDuration`.
///
/// Real file picking + duration/filesize reads are preserved from the interface.
/// Capture-view selection now uses the shared four-mode contract; Auto Detect
/// is resolved by the backend after the user confirms the trim window.
class UploadController extends StateNotifier<UploadState> {
  UploadController(this._ref) : super(const UploadState());

  final Ref _ref;

  CaptureViewMode get _defaultViewMode =>
      _ref.read(recordingDefaultsProvider).viewMode;

  Future<void> pickFile() async {
    // 手機端改用系統相簿影片選取器。部分 Android 裝置上的 file_picker
    // 在關閉選取器後不會把結果交回 Flutter，因此畫面看似毫無反應。
    if (kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      await _pickMobileVideo();
      return;
    }
    await _pickFilePickerVideo();
  }

  Future<void> _pickMobileVideo() async {
    try {
      final XFile? file = await ImagePicker().pickVideo(
        source: ImageSource.gallery,
      );
      if (file == null) {
        debugPrint('Video selection cancelled by user.');
        state = state.copyWith(selectionError: UploadSelectionError.cancelled);
        return;
      }

      // 先把檔名與大小顯示在畫面，再讀取時長，讓使用者立即得到回饋。
      final fileSize = await file.length();
      // Chrome 不提供可供 dart:io 使用的本機路徑；必須保留 bytes，
      // 後續才可用 multipart 上傳到 FastAPI。
      final Uint8List? fileBytes = kIsWeb ? await file.readAsBytes() : null;
      state = UploadState(
        fileName: file.name,
        fileSizeBytes: fileSize,
        filePath: file.path,
        fileBytes: fileBytes,
        durationError: null,
        selectionError: null,
        isProbingDuration: true,
        detectedViewMode: _defaultViewMode,
      );
      await _probeDuration(path: file.path, bytes: fileBytes);
    } catch (error, stackTrace) {
      debugPrint('Mobile video picker failed: $error\n$stackTrace');
      state = state.copyWith(selectionError: UploadSelectionError.unreadable);
    }
  }

  Future<void> _pickFilePickerVideo() async {
    late final PlatformFile file;
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowMultiple: false,
        // Web 沒有可用的本機 path；一律要求 bytes，才能在所有平台
        // 經由 multipart 送到後端。
        withData: true,
      );
      // 不要直接使用 `single`：少數平台的選取器可能會回傳空陣列，
      // 直接取值會拋出例外，UI 便無法更新。
      if (result == null || result.files.isEmpty) {
        debugPrint('Video selection cancelled or returned no files.');
        state = state.copyWith(
          selectionError: UploadSelectionError.noFileSelected,
        );
        return;
      }
      file = result.files.first;
    } catch (e, st) {
      // Known issue on web — see pubspec.yaml's file_picker comment.
      debugPrint('pickFiles failed: $e\n$st');
      state = const UploadState(
        selectionError: UploadSelectionError.pickerUnavailable,
      );
      return;
    }
    if (file.path == null && file.bytes == null) {
      state = const UploadState(
        selectionError: UploadSelectionError.unreadable,
      );
      return;
    }

    // 先更新畫面；讀取影片資訊期間也會立即顯示檔名與大小。
    state = UploadState(
      fileName: file.name,
      fileSizeBytes: file.size,
      filePath: file.path,
      fileBytes: file.bytes,
      durationError: null,
      selectionError: null,
      isProbingDuration: true,
      detectedViewMode: _defaultViewMode,
    );

    await _probeDuration(path: file.path, bytes: file.bytes);
  }

  Future<void> _probeDuration({String? path, Uint8List? bytes}) async {
    try {
      final duration = await probeVideoDuration(path: path, bytes: bytes);
      state = state.withProbedDuration(duration);
    } catch (error, stackTrace) {
      debugPrint('Unable to read selected video duration: $error\n$stackTrace');
      state = state.copyWith(
        durationError: UploadDurationError.unreadable,
        isProbingDuration: false,
      );
    }
  }

  void removeFile() {
    state = UploadState(detectedViewMode: _defaultViewMode);
  }

  /// the interface: `resetUploadScreen()`, called every time the Upload screen
  /// becomes active (see `showScreen()`).
  Future<void> reset() async {
    await _ref.read(recordingDefaultsProvider.notifier).loaded;
    if (!mounted) return;
    state = UploadState(detectedViewMode: _defaultViewMode);
  }

  void toggleDirectionOverride() {
    state = state.copyWith(showDirectionOverride: !state.showDirectionOverride);
  }

  void setViewMode(CaptureViewMode viewMode) {
    state = state.copyWith(detectedViewMode: viewMode);
  }
}

final uploadControllerProvider =
    StateNotifierProvider<UploadController, UploadState>(
      (ref) => UploadController(ref),
    );
