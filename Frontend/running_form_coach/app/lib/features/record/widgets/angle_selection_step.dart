import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/i18n/i18n_strings.dart';
import '../../../core/i18n/locale_provider.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/theme.dart';
import '../../../data/models/camera_direction.dart';
import '../../../shared/navigation/app_shell.dart';
import '../../../shared/widgets/fa_icon_map.dart';
import '../record_controller.dart';

/// Implements the interface's `#record-step-angle` (lines ~274-343).
class AngleSelectionStep extends ConsumerWidget {
  const AngleSelectionStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final selected = ref.watch(
      recordControllerProvider.select((s) => s.selectedViewMode),
    );

    return Container(
      color: tokens.surface,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () =>
                        ref.read(currentScreenProvider.notifier).state =
                            AppScreen.home,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: tokens.surfaceChip,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: FaIcon(
                          FontAwesomeIcons.arrowLeft,
                          size: 14,
                          color: tokens.textMuted3,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t('record.step1of2').toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: tokens.textMuted,
                        ),
                      ),
                      Text(
                        t('record.chooseAngle'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: tokens.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(height: 1, color: tokens.borderLight),
            // Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('record.choosePosition'),
                      style: TextStyle(fontSize: 11, color: tokens.textMuted),
                    ),
                    const SizedBox(height: 16),
                    for (final option in cameraDirectionOptions) ...[
                      _DirectionCard(
                        option: option,
                        selected: selected == option.mode,
                        tokens: tokens,
                      ),
                      if (option != cameraDirectionOptions.last)
                        const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tokens.primary50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: tokens.primary100),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: FaIcon(
                              FontAwesomeIcons.circleInfo,
                              size: 14,
                              color: AppBrandColors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tokens.textMuted3,
                                  height: 1.4,
                                ),
                                children: [
                                  TextSpan(text: t('capture.notSureInfo')),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(height: 1, color: tokens.borderLight),
            // Footer
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: _ContinueButton(
                enabled: selected != null,
                label: t('common.continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DirectionCard extends ConsumerWidget {
  const _DirectionCard({
    required this.option,
    required this.selected,
    required this.tokens,
  });

  final CameraDirectionOption option;
  final bool selected;
  final AppColorTokens tokens;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    return GestureDetector(
      onTap: () => ref
          .read(recordControllerProvider.notifier)
          .selectViewMode(option.mode),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? tokens.primary50 : tokens.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppBrandColors.primary : tokens.borderC,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: tokens.primary50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Transform.flip(
                  flipX: option.mirrored,
                  child: FaIcon(
                    faIconMap[option.icon],
                    size: 20,
                    color: AppBrandColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.label(locale),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: tokens.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    option.subtitle(locale),
                    style: TextStyle(fontSize: 12, color: tokens.textMuted2),
                  ),
                ],
              ),
            ),
            if (selected)
              Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(
                  color: AppBrandColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: FaIcon(
                    FontAwesomeIcons.check,
                    size: 10,
                    color: Colors.white,
                  ),
                ),
              )
            else
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.borderC2, width: 2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ContinueButton extends ConsumerWidget {
  const _ContinueButton({required this.enabled, required this.label});

  final bool enabled;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: IgnorePointer(
        ignoring: !enabled,
        child: GestureDetector(
          onTap: () =>
              ref.read(recordControllerProvider.notifier).goToCameraStep(),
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
                  label,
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
    );
  }
}
