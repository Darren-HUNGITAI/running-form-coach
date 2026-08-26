import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class AnalysisVisualizationPlayer extends StatefulWidget {
  const AnalysisVisualizationPlayer({
    required this.url,
    required this.direction,
    required this.loadingLabel,
    required this.playbackFailedLabel,
    required this.retryLabel,
    super.key,
  });

  final Uri url;
  final String direction;
  final String loadingLabel;
  final String playbackFailedLabel;
  final String retryLabel;

  @override
  State<AnalysisVisualizationPlayer> createState() =>
      _AnalysisVisualizationPlayerState();
}

class _AnalysisVisualizationPlayerState
    extends State<AnalysisVisualizationPlayer> {
  VideoPlayerController? _controller;
  bool _failed = false;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadVideo();
  }

  @override
  void didUpdateWidget(AnalysisVisualizationPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _loadVideo();
  }

  Future<void> _loadVideo() async {
    final generation = ++_loadGeneration;
    final url = widget.url;
    final previous = _controller;
    final previousFailed = _failed || (previous?.value.hasError ?? false);
    if (_failed && mounted) {
      setState(() => _failed = false);
    } else {
      _failed = false;
    }
    if (previous != null) {
      previous.removeListener(_handleControllerChange);
      final disposal = _disposeController(previous);
      if (previousFailed) {
        unawaited(disposal);
      } else {
        await disposal;
      }
    }
    if (!mounted || generation != _loadGeneration) return;

    final controller = VideoPlayerController.networkUrl(url);
    _controller = controller;
    controller.addListener(_handleControllerChange);
    try {
      await controller.initialize();
      await controller.setLooping(false);
      if (!mounted || generation != _loadGeneration) {
        controller.removeListener(_handleControllerChange);
        await controller.dispose();
      } else if (identical(_controller, controller)) {
        setState(() {});
      }
    } catch (error) {
      debugPrint('Analysis video playback initialization failed: $error');
      if (mounted &&
          generation == _loadGeneration &&
          identical(_controller, controller)) {
        setState(() => _failed = true);
      }
    }
  }

  void _handleControllerChange() {
    if (!mounted) return;
    final controller = _controller;
    if (!_failed && (controller?.value.hasError ?? false)) {
      debugPrint(
        'Analysis video playback failed: '
        '${controller?.value.errorDescription ?? 'unknown native error'}',
      );
      setState(() => _failed = true);
      return;
    }
    setState(() {});
  }

  void _retryPlayback() {
    _loadVideo();
  }

  Future<void> _disposeController(VideoPlayerController controller) async {
    try {
      await controller.dispose();
    } catch (error) {
      debugPrint('Failed to dispose analysis video: $error');
    }
  }

  Future<void> _togglePlayback() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      await controller.pause();
      return;
    }
    if (controller.value.position >= controller.value.duration) {
      await controller.seekTo(Duration.zero);
    }
    await controller.play();
  }

  @override
  void dispose() {
    _loadGeneration += 1;
    final controller = _controller;
    controller?.removeListener(_handleControllerChange);
    if (controller != null) unawaited(_disposeController(controller));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final hasPlaybackFailure = _failed || (controller?.value.hasError ?? false);
    final initialized =
        !hasPlaybackFailure && (controller?.value.isInitialized ?? false);
    final isPlaying = controller?.value.isPlaying ?? false;
    final duration = initialized ? controller!.value.duration : Duration.zero;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: const Color(0xFF07151D),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (initialized)
                Center(
                  child: AspectRatio(
                    aspectRatio: controller!.value.aspectRatio,
                    child: VideoPlayer(controller),
                  ),
                )
              else if (hasPlaybackFailure)
                _PlaybackFailure(
                  label: widget.playbackFailedLabel,
                  retryLabel: widget.retryLabel,
                  onRetry: _retryPlayback,
                )
              else
                _StatusLabel(label: widget.loadingLabel),
              if (initialized)
                Positioned.fill(
                  child: GestureDetector(
                    key: const Key('analysis-video-play-toggle'),
                    behavior: HitTestBehavior.opaque,
                    onTap: _togglePlayback,
                    child: isPlaying
                        ? const SizedBox.expand()
                        : Center(
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.play_arrow,
                                color: Color(0xFF0B2530),
                                size: 26,
                              ),
                            ),
                          ),
                  ),
                ),
              Positioned(
                top: 8,
                left: 8,
                child: _OverlayLabel(label: widget.direction),
              ),
              if (initialized)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: _OverlayLabel(label: _formatDuration(duration)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaybackFailure extends StatelessWidget {
  const _PlaybackFailure({
    required this.label,
    required this.retryLabel,
    required this.onRetry,
  });

  final String label;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.play_disabled_outlined,
            color: Colors.white70,
            size: 28,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 16),
            label: Text(retryLabel),
          ),
        ],
      ),
    );
  }
}

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

class _OverlayLabel extends StatelessWidget {
  const _OverlayLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}
