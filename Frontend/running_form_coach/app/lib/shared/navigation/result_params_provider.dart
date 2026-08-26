import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/session.dart';
import '../../data/models/camera_direction.dart';
import 'app_shell.dart';

/// Corresponds to the interface's `resultDirection` / `resultSessionOverride` /
/// `resultIsHistorical` / `resultReturnScreen` globals (script section,
/// ~line 1610-1614), which together decide what the Result screen shows and
/// where its back/Done button goes:
/// - `goToAnalyzing(direction)` (Record's Analyze button, Upload's Start
///   Analysis) sets direction only, override null, isHistorical false,
///   returnScreen home — Result then shows a freshly "analyzed" session.
/// - `viewSessionResult(session, returnScreen)` (Home's Recent Sessions,
///   History's session list) sets a specific past session to display.
///
/// `videoPath`/`sourceScreen`/`trimStartSeconds`/`trimEndSeconds` are new
/// (not in the interface): Record's Analyze button and Upload's Start Analysis
/// button now route through the Trim screen (`AppScreen.trim`) first, which
/// needs the raw clip's path + where to go back to, and which then fills in
/// the trim bounds before continuing on to Analyzing. Both null for the
/// historical-session path above, which never touches Trim.
class ResultParams {
  const ResultParams({
    this.viewType,
    this.sessionOverride,
    this.isHistorical = false,
    this.returnScreen = AppScreen.home,
    this.videoPath,
    this.videoBytes,
    this.sourceScreen,
    this.trimStartSeconds,
    this.trimEndSeconds,
    this.aiSuggestion,
    this.captureViewMode = CaptureViewMode.auto,
  });

  final String? viewType;
  final Session? sessionOverride;
  final bool isHistorical;
  final AppScreen returnScreen;
  final String? videoPath;

  /// Flutter Web 沒有可交給 dart:io 的影片路徑，保留原始 bytes 供 API 上傳。
  final Uint8List? videoBytes;
  final AppScreen? sourceScreen;
  final double? trimStartSeconds;
  final double? trimEndSeconds;
  final String? aiSuggestion;
  final CaptureViewMode captureViewMode;

  ResultParams copyWith({
    String? viewType,
    double? trimStartSeconds,
    double? trimEndSeconds,
    Session? sessionOverride,
    String? aiSuggestion,
    CaptureViewMode? captureViewMode,
  }) {
    return ResultParams(
      viewType: viewType ?? this.viewType,
      sessionOverride: sessionOverride ?? this.sessionOverride,
      isHistorical: isHistorical,
      returnScreen: returnScreen,
      videoPath: videoPath,
      videoBytes: videoBytes,
      sourceScreen: sourceScreen,
      trimStartSeconds: trimStartSeconds ?? this.trimStartSeconds,
      trimEndSeconds: trimEndSeconds ?? this.trimEndSeconds,
      aiSuggestion: aiSuggestion ?? this.aiSuggestion,
      captureViewMode: captureViewMode ?? this.captureViewMode,
    );
  }
}

final resultParamsProvider = StateProvider<ResultParams>(
  (ref) => const ResultParams(),
);
