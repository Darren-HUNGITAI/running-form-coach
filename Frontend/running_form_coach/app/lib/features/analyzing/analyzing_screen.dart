import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/api_error_localizer.dart';
import '../../core/i18n/locale_provider.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/theme.dart';
import '../../data/models/camera_direction.dart';
import '../../shared/navigation/app_shell.dart';
import '../../shared/widgets/score_ring.dart';
import 'analyzing_controller.dart';

/// Analysis progress screen backed by the real API request. An indeterminate
/// Auto Detect response overlays the required three-choice manual sheet.
class AnalyzingScreen extends ConsumerWidget {
  const AnalyzingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AppScreen>(currentScreenProvider, (previous, next) {
      if (next == AppScreen.analyzing && previous != AppScreen.analyzing) {
        ref.read(analyzingControllerProvider.notifier).start();
      }
    });

    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final state = ref.watch(analyzingControllerProvider);

    final stepKeys = [
      'analyzing.step0',
      'analyzing.step1',
      'analyzing.step2',
      'analyzing.step3',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0B1620),
      body: Stack(
        children: [
          SizedBox.expand(
            child: SafeArea(
              left: false,
              right: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ScoreRing(
                      size: 160,
                      score: state.progress,
                      viewBoxRadius: 42,
                      viewBoxStrokeWidth: 6,
                      trackColor: Colors.white.withValues(alpha: 0.1),
                      ringColor: state.complete
                          ? const Color(0xFF10B981)
                          : AppBrandColors.primary,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${state.progress}%',
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            t('analyzing.ringLabel').toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF94A3B8),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      state.complete
                          ? t('analyzing.titleComplete')
                          : t('analyzing.title'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      state.complete
                          ? t('analyzing.subtitleComplete')
                          : state.error == null
                          ? t('analyzing.subtitle').replaceAll('<br>', '\n')
                          : localizeApiError(locale, state.error!),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: state.error == null
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFFFCA5A5),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 32),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Column(
                        children: [
                          for (var i = 0; i < stepKeys.length; i++) ...[
                            _AnalyzingStepRow(
                              label: t(stepKeys[i]),
                              index: i,
                              currentStepIndex: state.currentStepIndex,
                            ),
                            if (i != stepKeys.length - 1)
                              const SizedBox(height: 12),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                    if (state.error != null)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton(
                            onPressed: () => ref
                                .read(analyzingControllerProvider.notifier)
                                .start(),
                            child: Text(t('common.retry')),
                          ),
                          TextButton(
                            onPressed: () =>
                                ref.read(currentScreenProvider.notifier).state =
                                    AppScreen.home,
                            child: Text(t('common.cancel')),
                          ),
                        ],
                      )
                    else if (!state.complete)
                      GestureDetector(
                        onTap: () {
                          ref
                              .read(analyzingControllerProvider.notifier)
                              .cancel();
                          ref.read(currentScreenProvider.notifier).state =
                              AppScreen.home;
                        },
                        child: Text(
                          t('common.cancel'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: GestureDetector(
                          onTap: () =>
                              ref.read(currentScreenProvider.notifier).state =
                                  AppScreen.result,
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
                                  t('analyzing.viewResults'),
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
                  ],
                ),
              ),
            ),
          ),
          if (state.requiresViewSelection)
            Positioned.fill(
              child: CaptureViewSelectionSheet(
                onSelected: (mode) {
                  ref
                      .read(analyzingControllerProvider.notifier)
                      .selectCaptureView(mode);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class CaptureViewSelectionSheet extends StatelessWidget {
  const CaptureViewSelectionSheet({required this.onSelected, super.key});

  final ValueChanged<CaptureViewMode> onSelected;

  static const _manualModes = [
    CaptureViewMode.posterior,
    CaptureViewMode.sideLeft,
    CaptureViewMode.sideRight,
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final locale = appLocaleFromSystem(Localizations.localeOf(context));
    String t(String key) => I18nStrings.t(locale, key);
    return Material(
      color: Colors.black.withValues(alpha: 0.55),
      child: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.surfaceChip2,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  t('analyzing.selectCameraAngle'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: tokens.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  t('analyzing.selectCameraAngleHint'),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: tokens.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                for (final mode in _manualModes) ...[
                  _CaptureViewChoice(mode: mode, onTap: () => onSelected(mode)),
                  if (mode != _manualModes.last) const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CaptureViewChoice extends StatelessWidget {
  const _CaptureViewChoice({required this.mode, required this.onTap});

  final CaptureViewMode mode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final locale = appLocaleFromSystem(Localizations.localeOf(context));
    return Material(
      color: tokens.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(color: tokens.borderC),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  mode.label(locale),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink,
                  ),
                ),
              ),
              const FaIcon(
                FontAwesomeIcons.chevronRight,
                size: 12,
                color: AppBrandColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnalyzingStepRow extends StatelessWidget {
  const _AnalyzingStepRow({
    required this.label,
    required this.index,
    required this.currentStepIndex,
  });

  final String label;
  final int index;
  final int currentStepIndex;

  @override
  Widget build(BuildContext context) {
    final done = index < currentStepIndex;
    final active = index == currentStepIndex;
    final pending = index > currentStepIndex;

    return Opacity(
      opacity: pending ? 0.4 : 1,
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: done
                  ? const FaIcon(
                      FontAwesomeIcons.check,
                      size: 11,
                      color: Color(0xFF34D399),
                    )
                  : active
                  ? const _SpinningIcon()
                  : Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.3),
                        shape: BoxShape.circle,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(fontSize: 14, color: Color(0xFFCBD5E1)),
          ),
        ],
      ),
    );
  }
}

class _SpinningIcon extends StatefulWidget {
  const _SpinningIcon();

  @override
  State<_SpinningIcon> createState() => _SpinningIconState();
}

class _SpinningIconState extends State<_SpinningIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: const FaIcon(
        FontAwesomeIcons.circleNotch,
        size: 11,
        color: AppBrandColors.primary,
      ),
    );
  }
}
