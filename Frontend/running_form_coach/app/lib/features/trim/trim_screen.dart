import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../core/theme/colors.dart';
import '../../shared/navigation/app_shell.dart';
import '../../shared/navigation/result_params_provider.dart';
import 'trim_controller.dart';

/// Sits between capture/upload and analysis so the user can choose a clip range.
/// The raw clip may be longer than the backend
/// needs to process, so the user drags two handles to pick the 10-30s window
/// (matches the existing "Record 10-30 seconds" guideline copy) that best
/// shows their running form. Dragging a handle live-seeks the preview to
/// that frame, like a video editor's scrub — no separate thumbnail strip.
class TrimScreen extends ConsumerStatefulWidget {
  const TrimScreen({super.key});

  @override
  ConsumerState<TrimScreen> createState() => _TrimScreenState();
}

class _TrimScreenState extends ConsumerState<TrimScreen> {
  VideoPlayerController? _controller;
  String? _loadedPath;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _loadVideo(String? path) async {
    // Known limitation, not new here: on web, file_picker's picked file has
    // no real path (see pubspec.yaml's file_picker comment) — Upload's flow
    // can't reach here with a file selected in that case anyway.
    if (path == null || path == _loadedPath) return;
    _loadedPath = path;

    final old = _controller;
    _controller = null;
    await old?.dispose();

    final controller = kIsWeb
        ? VideoPlayerController.networkUrl(Uri.parse(path))
        : VideoPlayerController.file(File(path));
    await controller.initialize();
    if (!mounted) return;
    ref
        .read(trimControllerProvider.notifier)
        .initialize(controller.value.duration);
    setState(() => _controller = controller);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AppScreen>(currentScreenProvider, (previous, next) {
      if (next == AppScreen.trim && previous != AppScreen.trim) {
        final path = ref.read(resultParamsProvider).videoPath;
        if (path == null) {
          // No real file path to preview/trim — e.g. Upload's known
          // file_picker web issue (see pubspec.yaml). Don't strand the user
          // on a screen that can never become ready; fall back to the
          // pre-Trim behavior of going straight to Analyzing.
          Future.microtask(
            () => ref.read(currentScreenProvider.notifier).state =
                AppScreen.analyzing,
          );
          return;
        }
        _loadVideo(path);
      }
    });

    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final trimState = ref.watch(trimControllerProvider);
    final params = ref.watch(resultParamsProvider);
    final controller = _controller;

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
                    onTap: () =>
                        ref.read(currentScreenProvider.notifier).state =
                            params.sourceScreen ?? AppScreen.home,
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
                  Text(
                    t('trim.title'),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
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
                        child:
                            controller == null ||
                                !controller.value.isInitialized
                            ? const AspectRatio(
                                aspectRatio: 9 / 16,
                                child: ColoredBox(color: Color(0xFF0A1319)),
                              )
                            : AspectRatio(
                                aspectRatio: controller.value.aspectRatio,
                                child: VideoPlayer(controller),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                t('trim.instructions'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF94A3B8),
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: trimState.ready
                  ? _TrimTimeline(controller: controller, trimState: trimState)
                  : const SizedBox(
                      height: 44,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppBrandColors.primary,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            Text(
              '${t('trim.selectedLength')}${_formatDuration(trimState.selectedLength)}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Opacity(
                opacity: trimState.ready ? 1 : 0.4,
                child: IgnorePointer(
                  ignoring: !trimState.ready,
                  child: GestureDetector(
                    onTap: () {
                      ref
                          .read(resultParamsProvider.notifier)
                          .state = params.copyWith(
                        trimStartSeconds:
                            trimState.trimStart.inMilliseconds / 1000,
                        trimEndSeconds: trimState.trimEnd.inMilliseconds / 1000,
                      );
                      ref.read(currentScreenProvider.notifier).state =
                          AppScreen.analyzing;
                    },
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: AppBrandColors.gradientHeader,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            t('trim.confirm'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const FaIcon(
                            FontAwesomeIcons.arrowRight,
                            size: 12,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatDuration(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$m:$s';
}

class _TrimTimeline extends ConsumerWidget {
  const _TrimTimeline({required this.controller, required this.trimState});

  final VideoPlayerController? controller;
  final TrimState trimState;

  static const _handleWidth = 20.0;
  static const _handleHeight = 32.0;
  static const _trackHeight = 6.0;
  static const _rowHeight = 44.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(trimControllerProvider.notifier);
    final total = trimState.totalDuration;

    double fractionOf(Duration d) =>
        total.inMicroseconds == 0 ? 0 : d.inMicroseconds / total.inMicroseconds;

    return LayoutBuilder(
      builder: (context, constraints) {
        final trackWidth = constraints.maxWidth;
        final maxLeft = trackWidth > _handleWidth
            ? trackWidth - _handleWidth
            : 0.0;

        Duration durationFromDelta(double dxPixels) {
          if (trackWidth == 0) return Duration.zero;
          final micros = total.inMicroseconds * (dxPixels / trackWidth);
          return Duration(microseconds: micros.round());
        }

        final startLeft =
            (trackWidth * fractionOf(trimState.trimStart) - _handleWidth / 2)
                .clamp(0.0, maxLeft);
        final endLeft =
            (trackWidth * fractionOf(trimState.trimEnd) - _handleWidth / 2)
                .clamp(0.0, maxLeft);
        final rangeLeft = trackWidth * fractionOf(trimState.trimStart);
        final rangeWidth =
            (trackWidth *
                    (fractionOf(trimState.trimEnd) -
                        fractionOf(trimState.trimStart)))
                .clamp(0.0, trackWidth);

        return SizedBox(
          width: trackWidth,
          height: _rowHeight,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: (_rowHeight - _trackHeight) / 2,
                child: Container(
                  height: _trackHeight,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: rangeLeft,
                width: rangeWidth,
                top: (_rowHeight - _trackHeight) / 2,
                child: Container(
                  height: _trackHeight,
                  decoration: BoxDecoration(
                    color: AppBrandColors.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: startLeft,
                top: (_rowHeight - _handleHeight) / 2,
                child: _Handle(
                  onDragStart: () => notifier.setActiveHandle(TrimHandle.start),
                  onDragUpdate: (dx) {
                    final current = ref.read(trimControllerProvider).trimStart;
                    notifier.dragStart(current + durationFromDelta(dx));
                    controller?.seekTo(
                      ref.read(trimControllerProvider).trimStart,
                    );
                  },
                  onDragEnd: () => notifier.setActiveHandle(null),
                ),
              ),
              Positioned(
                left: endLeft,
                top: (_rowHeight - _handleHeight) / 2,
                child: _Handle(
                  onDragStart: () => notifier.setActiveHandle(TrimHandle.end),
                  onDragUpdate: (dx) {
                    final current = ref.read(trimControllerProvider).trimEnd;
                    notifier.dragEnd(current + durationFromDelta(dx));
                    controller?.seekTo(
                      ref.read(trimControllerProvider).trimEnd,
                    );
                  },
                  onDragEnd: () => notifier.setActiveHandle(null),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle({
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final VoidCallback onDragStart;
  final ValueChanged<double> onDragUpdate;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => onDragStart(),
      onHorizontalDragUpdate: (details) => onDragUpdate(details.delta.dx),
      onHorizontalDragEnd: (_) => onDragEnd(),
      child: Container(
        width: 20,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
              color: const Color(0xFF64748B),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }
}
