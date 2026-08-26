import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/i18n/i18n_strings.dart';
import '../../../core/i18n/locale_provider.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/theme.dart';
import '../../../data/models/camera_direction.dart';
import '../../../shared/settings/recording_defaults_provider.dart';
import '../settings_controller.dart';

/// Implements the interface's `#angle-sheet` (lines ~924-950).
class AngleSheet extends ConsumerWidget {
  const AngleSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final defaults = ref.watch(recordingDefaultsProvider);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () =>
                ref.read(angleSheetOpenProvider.notifier).state = false,
            child: Container(color: Colors.black.withValues(alpha: 0.4)),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.surfaceChip2,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            t('settings.defaultAngle'),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: tokens.ink,
                            ),
                          ),
                          GestureDetector(
                            onTap: () =>
                                ref
                                        .read(angleSheetOpenProvider.notifier)
                                        .state =
                                    false,
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: tokens.surfaceChip,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: FaIcon(
                                  FontAwesomeIcons.xmark,
                                  size: 14,
                                  color: tokens.textMuted2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      for (final option in captureViewModeOptions) ...[
                        _AngleOption(
                          label: option.label(locale),
                          selected: defaults.viewMode == option.mode,
                          onTap: () {
                            ref
                                .read(recordingDefaultsProvider.notifier)
                                .setViewMode(option.mode);
                            Future.delayed(
                              const Duration(milliseconds: 200),
                              () {
                                ref
                                        .read(angleSheetOpenProvider.notifier)
                                        .state =
                                    false;
                              },
                            );
                          },
                        ),
                        if (option != captureViewModeOptions.last)
                          const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AngleOption extends StatelessWidget {
  const _AngleOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? tokens.primary50 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppBrandColors.primary : tokens.borderC,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: tokens.ink,
              ),
            ),
            if (selected)
              const FaIcon(
                FontAwesomeIcons.check,
                size: 12,
                color: AppBrandColors.primary,
              ),
          ],
        ),
      ),
    );
  }
}
