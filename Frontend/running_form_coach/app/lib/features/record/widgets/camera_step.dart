import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/i18n/i18n_strings.dart';
import '../../../core/i18n/locale_provider.dart';
import '../../../core/theme/colors.dart';
import '../../../data/models/camera_direction.dart';
import '../../../shared/navigation/app_shell.dart';
import '../record_controller.dart';
import 'record_guidelines_modal.dart';

/// Implements the interface's `#record-step-camera` (lines ~345-435). The camera
/// preview itself is real (see [RecordController]) — everything else
/// (guide-frame overlay, controls, guidelines modal) is a 1:1 visual port.
class CameraStep extends ConsumerWidget {
  const CameraStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recordControllerProvider);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final isLandscape = state.orientation == RecordOrientation.landscape;

    return Container(
      color: const Color(0xFF0B1620),
      child: Stack(
        children: [
          Positioned.fill(child: _CameraPreviewArea(state: state)),
          Positioned.fill(child: _GuideFrame(isLandscape: isLandscape)),
          SafeArea(
            child: Column(
              children: [
                _TopBar(t: t),
                if (state.attemptNotice != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                    child: _AttemptNotice(notice: state.attemptNotice!),
                  ),
                if (state.isRecording)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: _TimerPill(),
                  ),
                const Spacer(),
                const _BottomControls(),
              ],
            ),
          ),
          if (state.showGuidelinesModal) const RecordGuidelinesModal(),
        ],
      ),
    );
  }
}

class _CameraPreviewArea extends ConsumerWidget {
  const _CameraPreviewArea({required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref
        .read(recordControllerProvider.notifier)
        .cameraController;

    if (state.cameraError != null) {
      final locale = ref.watch(localeProvider);
      final errorKey = switch (state.cameraError!) {
        RecordCameraError.unavailable => 'record.cameraUnavailable',
        RecordCameraError.accessFailed => 'record.cameraAccessFailed',
        RecordCameraError.recordingFailed => 'record.recordingFailed',
      };
      return Container(
        color: const Color(0xFF0B1620),
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(
            I18nStrings.t(locale, errorKey),
            style: const TextStyle(color: Colors.white70, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (!state.cameraReady ||
        controller == null ||
        !controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: AppBrandColors.primary),
      );
    }
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controller.value.previewSize?.height ?? 1,
          height: controller.value.previewSize?.width ?? 1,
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}

class _AttemptNotice extends ConsumerWidget {
  const _AttemptNotice({required this.notice});

  final RecordAttemptNotice notice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final messageKey = switch (notice) {
      RecordAttemptNotice.tooShort => 'record.recordingTooShort',
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF7F1D1D).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Text(
        I18nStrings.t(locale, messageKey),
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _GuideFrame extends StatelessWidget {
  const _GuideFrame({required this.isLandscape});

  final bool isLandscape;

  @override
  Widget build(BuildContext context) {
    final padding = isLandscape
        ? const EdgeInsets.symmetric(horizontal: 12, vertical: 152)
        : const EdgeInsets.only(left: 40, right: 40, top: 96, bottom: 112);

    return IgnorePointer(
      child: Padding(
        padding: padding,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 2,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -1,
                left: -1,
                child: _CornerBracket(top: true, left: true),
              ),
              Positioned(
                top: -1,
                right: -1,
                child: _CornerBracket(top: true, left: false),
              ),
              Positioned(
                bottom: -1,
                left: -1,
                child: _CornerBracket(top: false, left: true),
              ),
              Positioned(
                bottom: -1,
                right: -1,
                child: _CornerBracket(top: false, left: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CornerBracket extends StatelessWidget {
  const _CornerBracket({required this.top, required this.left});

  final bool top;
  final bool left;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        border: Border(
          top: top
              ? const BorderSide(color: AppBrandColors.primary, width: 4)
              : BorderSide.none,
          bottom: !top
              ? const BorderSide(color: AppBrandColors.primary, width: 4)
              : BorderSide.none,
          left: left
              ? const BorderSide(color: AppBrandColors.primary, width: 4)
              : BorderSide.none,
          right: !left
              ? const BorderSide(color: AppBrandColors.primary, width: 4)
              : BorderSide.none,
        ),
        borderRadius: BorderRadius.only(
          topLeft: top && left ? const Radius.circular(8) : Radius.zero,
          topRight: top && !left ? const Radius.circular(8) : Radius.zero,
          bottomLeft: !top && left ? const Radius.circular(8) : Radius.zero,
          bottomRight: !top && !left ? const Radius.circular(8) : Radius.zero,
        ),
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.t});

  final String Function(String) t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recordControllerProvider);
    final locale = ref.watch(localeProvider);
    final selected = state.selectedViewMode?.label(locale) ?? '';
    final ratioLabel = state.orientation == RecordOrientation.landscape
        ? '16:9'
        : '9:16';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _RoundIconButton(
            icon: FontAwesomeIcons.arrowLeft,
            onTap: () =>
                ref.read(recordControllerProvider.notifier).backToAngleStep(),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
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
                  selected,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              GestureDetector(
                onTap: () => ref
                    .read(recordControllerProvider.notifier)
                    .toggleOrientation(),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const FaIcon(
                        FontAwesomeIcons.crop,
                        size: 11,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        ratioLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _RoundIconButton(icon: FontAwesomeIcons.bolt, onTap: () {}),
              const SizedBox(width: 8),
              _RoundIconButton(
                icon: FontAwesomeIcons.circleInfo,
                onTap: () => ref
                    .read(recordControllerProvider.notifier)
                    .showGuidelines(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final FaIconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.4),
          shape: BoxShape.circle,
        ),
        child: FaIcon(icon, size: 14, color: Colors.white),
      ),
    );
  }
}

class _TimerPill extends ConsumerStatefulWidget {
  const _TimerPill();

  @override
  ConsumerState<_TimerPill> createState() => _TimerPillState();
}

class _TimerPillState extends ConsumerState<_TimerPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timerText = ref.watch(
      recordControllerProvider.select((s) => s.timerText),
    );
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeTransition(
              opacity: _pulse,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              timerText,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomControls extends ConsumerWidget {
  const _BottomControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRecording = ref.watch(
      recordControllerProvider.select((s) => s.isRecording),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => ref.read(currentScreenProvider.notifier).state =
                AppScreen.upload,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const FaIcon(
                FontAwesomeIcons.images,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
          GestureDetector(
            onTap: () =>
                ref.read(recordControllerProvider.notifier).toggleRecording(),
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
              ),
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: isRecording ? 24 : 28,
                  height: isRecording ? 24 : 28,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(isRecording ? 6 : 999),
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const FaIcon(
              FontAwesomeIcons.cameraRotate,
              size: 18,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
