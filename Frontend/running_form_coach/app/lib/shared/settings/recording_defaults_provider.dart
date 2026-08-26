import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/camera_direction.dart';

const defaultCaptureViewPreferenceKey = 'running_form_coach_default_capture_view';

class RecordingDefaults {
  const RecordingDefaults({required this.viewMode, required this.ratio});

  final CaptureViewMode viewMode;
  final String ratio;

  RecordingDefaults copyWith({CaptureViewMode? viewMode, String? ratio}) {
    return RecordingDefaults(
      viewMode: viewMode ?? this.viewMode,
      ratio: ratio ?? this.ratio,
    );
  }
}

class RecordingDefaultsController extends StateNotifier<RecordingDefaults> {
  RecordingDefaultsController()
    : super(
        const RecordingDefaults(viewMode: CaptureViewMode.auto, ratio: '9:16'),
      ) {
    loaded = _restore();
  }

  late final Future<void> loaded;

  Future<void> _restore() async {
    final preferences = await SharedPreferences.getInstance();
    state = state.copyWith(
      viewMode: captureViewModeFromStorage(
        preferences.getString(defaultCaptureViewPreferenceKey),
      ),
    );
  }

  Future<void> setViewMode(CaptureViewMode viewMode) async {
    state = state.copyWith(viewMode: viewMode);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      defaultCaptureViewPreferenceKey,
      viewMode.storageValue,
    );
  }

  void setRatio(String ratio) {
    state = state.copyWith(ratio: ratio);
  }
}

final recordingDefaultsProvider =
    StateNotifierProvider<RecordingDefaultsController, RecordingDefaults>(
      (ref) => RecordingDefaultsController(),
    );
