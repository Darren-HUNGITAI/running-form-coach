import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/i18n/i18n_strings.dart';
import '../../../core/i18n/locale_provider.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/theme.dart';
import '../../../data/models/nav_option.dart';
import '../../../shared/widgets/fa_icon_map.dart';
import '../settings_controller.dart';

/// Implements the interface's `#nav-customize-sheet` (lines ~952-999) — pick
/// exactly 3 shortcuts for the bottom nav's middle slots, with reordering.
class NavCustomizeSheet extends ConsumerWidget {
  const NavCustomizeSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final selection = ref.watch(navCustomizeSelectionProvider);
    final actions = ref.read(settingsActionsProvider);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () => ref.read(navCustomizeSheetOpenProvider.notifier).state = false,
            child: Container(color: Colors.black.withValues(alpha: 0.4)),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
            decoration: BoxDecoration(color: tokens.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Container(width: 40, height: 4, decoration: BoxDecoration(color: tokens.surfaceChip2, borderRadius: BorderRadius.circular(999))),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('settings.navCustomize'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: tokens.ink)),
                          Text('${selection.length}/3', style: TextStyle(fontSize: 11, color: tokens.textMuted)),
                        ],
                      ),
                      GestureDetector(
                        onTap: () => ref.read(navCustomizeSheetOpenProvider.notifier).state = false,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(color: tokens.surfaceChip, shape: BoxShape.circle),
                          child: Center(child: FaIcon(FontAwesomeIcons.xmark, size: 14, color: tokens.textMuted2)),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('settings.navOrderLabel').toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: tokens.textMuted, letterSpacing: 0.5)),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 68),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: tokens.surfaceAlt, borderRadius: BorderRadius.circular(16)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < selection.length; i++) ...[
                              _OrderChip(
                                keyOption: selection[i],
                                onMoveLeft: i > 0 ? () => actions.moveNavCustomizeOption(i, -1) : null,
                                onMoveRight: i < selection.length - 1 ? () => actions.moveNavCustomizeOption(i, 1) : null,
                              ),
                              if (i != selection.length - 1) const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        for (final key in NavOptionKey.values) ...[
                          _OptionRow(t: t, keyOption: key, selected: selection.contains(key), onTap: () => actions.toggleNavCustomizeOption(key)),
                          if (key != NavOptionKey.values.last) const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: GestureDetector(
                    onTap: actions.saveNavCustomization,
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(gradient: AppBrandColors.gradientHeader, borderRadius: BorderRadius.circular(12)),
                      child: Center(child: Text(t('common.save'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white))),
                    ),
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

class _OrderChip extends StatelessWidget {
  const _OrderChip({required this.keyOption, this.onMoveLeft, this.onMoveRight});

  final NavOptionKey keyOption;
  final VoidCallback? onMoveLeft;
  final VoidCallback? onMoveRight;

  @override
  Widget build(BuildContext context) {
    final def = quickActionNavDefs[keyOption]!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(color: AppBrandColors.primary, shape: BoxShape.circle),
          child: Center(child: FaIcon(faIconMap[def.icon], size: 15, color: Colors.white)),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: onMoveLeft,
              child: FaIcon(FontAwesomeIcons.chevronLeft, size: 9, color: onMoveLeft == null ? Colors.grey.shade300 : Colors.grey.shade500),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onMoveRight,
              child: FaIcon(FontAwesomeIcons.chevronRight, size: 9, color: onMoveRight == null ? Colors.grey.shade300 : Colors.grey.shade500),
            ),
          ],
        ),
      ],
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.t, required this.keyOption, required this.selected, required this.onTap});

  final String Function(String) t;
  final NavOptionKey keyOption;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final def = quickActionNavDefs[keyOption]!;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? tokens.primary50 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? AppBrandColors.primary : tokens.borderC, width: 2),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: tokens.primary50, shape: BoxShape.circle),
              child: Center(child: FaIcon(faIconMap[def.icon], size: 14, color: AppBrandColors.primary)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(t(def.labelKey), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: tokens.ink))),
            if (selected) const FaIcon(FontAwesomeIcons.check, size: 12, color: AppBrandColors.primary),
          ],
        ),
      ),
    );
  }
}
