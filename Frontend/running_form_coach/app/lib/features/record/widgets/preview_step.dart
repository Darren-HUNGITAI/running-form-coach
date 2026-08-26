import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../../core/i18n/i18n_strings.dart';
import '../../../core/i18n/locale_provider.dart';
import '../../../core/theme/colors.dart';
import '../../../data/models/camera_direction.dart';
import '../../../shared/navigation/result_params_provider.dart';
import '../../../shared/navigation/app_shell.dart';
import '../record_controller.dart';

/// Implements the interface's `#record-step-preview` (lines ~438-476). The clip
/// preview plays the actually-recorded file (via `video_player`) since this
/// screen now has a real camera behind it — the interface's version was a static
/// placeholder because its "recording" was entirely fake.
class PreviewStep extends ConsumerWidget {
  const PreviewStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final state = ref.watch(recordControllerProvider);
    final controllerNotifier = ref.read(recordControllerProvider.notifier);

    return Container(
      color: const Color(0xFF0B1620),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: controllerNotifier.retakeRecording,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: FaIcon(
                          FontAwesomeIcons.xmark,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const FaIcon(
                          FontAwesomeIcons.video,
                          size: 11,
                          color: AppBrandColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          state.selectedViewMode?.label(locale) ?? '',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 36, height: 36),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 240),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                        child: state.recordedVideoPath == null
                            ? const AspectRatio(
                                aspectRatio: 9 / 16,
                                child: ColoredBox(color: Color(0xFF0A1319)),
                              )
                            : _VideoPreviewPlayer(
                                path: state.recordedVideoPath!,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                t('record.reviewClip'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Row(
                children: [
                  Expanded(
                    child: _PreviewActionButton(
                      icon: FontAwesomeIcons.rotateLeft,
                      label: t('record.retake'),
                      onTap: controllerNotifier.retakeRecording,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PreviewActionButton(
                      icon: state.saved
                          ? FontAwesomeIcons.check
                          : FontAwesomeIcons.floppyDisk,
                      label: state.saved ? t('common.saved') : t('common.save'),
                      onTap: controllerNotifier.saveRecording,
                      highlighted: state.saved,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PreviewActionButton(
                      icon: FontAwesomeIcons.arrowRight,
                      label: t('record.next'),
                      // the interface: `goToAnalyzing(selectedDirection)`. Now
                      // goes to the Trim screen first (new — not in
                      // the interface), not straight to Analyzing, so this reads
                      // as "Next" rather than "Analyze".
                      onTap: state.recordedVideoPath == null
                          ? null
                          : () {
                              controllerNotifier.handoffToTrim();
                              ref
                                  .read(resultParamsProvider.notifier)
                                  .state = ResultParams(
                                captureViewMode:
                                    state.selectedViewMode ??
                                    CaptureViewMode.auto,
                                videoPath: state.recordedVideoPath,
                                sourceScreen: AppScreen.record,
                              );
                              ref.read(currentScreenProvider.notifier).state =
                                  AppScreen.trim;
                            },
                      gradient: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewActionButton extends StatelessWidget {
  const _PreviewActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
    this.gradient = false,
  });

  final FaIconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool highlighted;
  final bool gradient;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: gradient ? AppBrandColors.gradientHeader : null,
          color: gradient
              ? null
              : (highlighted
                    ? const Color(0x3310B981)
                    : Colors.white.withValues(
                        alpha: onTap == null ? 0.04 : 0.1,
                      )),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FaIcon(
              icon,
              size: 16,
              color: onTap == null
                  ? Colors.white38
                  : (highlighted ? const Color(0xFF6EE7B7) : Colors.white),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: onTap == null
                    ? Colors.white38
                    : (highlighted ? const Color(0xFF6EE7B7) : Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoPreviewPlayer extends StatefulWidget {
  const _VideoPreviewPlayer({required this.path});

  final String path;

  @override
  State<_VideoPreviewPlayer> createState() => _VideoPreviewPlayerState();
}

class _VideoPreviewPlayerState extends State<_VideoPreviewPlayer> {
  late final VideoPlayerController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    // On web, `camera`'s XFile.path is a blob: URL, not a real filesystem
    // path — dart:io's File() throws there. Native platforms give a real
    // path, where .file() is correct instead.
    _controller = kIsWeb
        ? VideoPlayerController.networkUrl(Uri.parse(widget.path))
        : VideoPlayerController.file(File(widget.path));
    _controller
      ..initialize().then((_) {
        if (mounted) setState(() => _ready = true);
      })
      ..addListener(() {
        if (mounted) setState(() {});
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _durationText {
    final d = _ready ? _controller.value.duration : Duration.zero;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const AspectRatio(
        aspectRatio: 9 / 16,
        child: ColoredBox(
          color: Color(0xFF0A1319),
          child: Center(
            child: CircularProgressIndicator(color: AppBrandColors.primary),
          ),
        ),
      );
    }
    return AspectRatio(
      aspectRatio: _controller.value.aspectRatio,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          VideoPlayer(_controller),
          GestureDetector(
            onTap: () => setState(
              () => _controller.value.isPlaying
                  ? _controller.pause()
                  : _controller.play(),
            ),
            child: AnimatedOpacity(
              opacity: _controller.value.isPlaying ? 0 : 1,
              duration: const Duration(milliseconds: 150),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.play_arrow,
                    color: Color(0xFF0B1620),
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _durationText,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
