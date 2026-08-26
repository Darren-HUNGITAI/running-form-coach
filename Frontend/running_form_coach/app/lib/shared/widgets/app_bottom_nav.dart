import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/theme.dart';
import '../../data/models/nav_option.dart';
import '../navigation/app_shell.dart';
import '../navigation/nav_customization_provider.dart';
import 'fa_icon_map.dart';

/// Implements the interface's `.app-bottom-nav` markup + `renderNavMiddleSlots()`
/// (script section, ~line 2673): Home and Settings are fixed on the ends;
/// the 3 middle slots come from [navMiddleSlotsProvider] (customizable in
/// Settings, Phase 5).
class AppBottomNav extends ConsumerWidget {
  const AppBottomNav({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final current = ref.watch(currentScreenProvider);
    final middleSlots = ref.watch(navMiddleSlotsProvider);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(top: BorderSide(color: tokens.borderC)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _NavItem(
            icon: 'fa-house',
            labelKey: 'nav.home',
            active: current == AppScreen.home,
            onTap: () =>
                ref.read(currentScreenProvider.notifier).state = AppScreen.home,
          ),
          for (final key in middleSlots)
            _buildMiddleSlot(context, ref, key, current),
          _NavItem(
            icon: 'fa-gear',
            labelKey: 'nav.settings',
            active: current == AppScreen.settings,
            onTap: () => ref.read(currentScreenProvider.notifier).state =
                AppScreen.settings,
          ),
        ],
      ),
    );
  }

  Widget _buildMiddleSlot(
    BuildContext context,
    WidgetRef ref,
    NavOptionKey key,
    AppScreen current,
  ) {
    final def = quickActionNavDefs[key]!;
    if (def.special) {
      return _RecordFab(onTap: () => _showCaptureChoice(context, ref));
    }
    return _NavItem(
      icon: def.icon,
      labelKey: def.labelKey,
      active: current == def.target,
      onTap: () => ref.read(currentScreenProvider.notifier).state = def.target,
    );
  }

  void _showCaptureChoice(BuildContext context, WidgetRef ref) {
    final locale = ref.read(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: SizedBox(
                width: 36,
                height: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.all(Radius.circular(999)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t('capture.startAnalysis'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _CaptureChoice(
              icon: FontAwesomeIcons.video,
              title: t('capture.recordVideo'),
              subtitle: t('capture.recordVideoSubtitle'),
              onTap: () {
                Navigator.pop(sheetContext);
                ref.read(currentScreenProvider.notifier).state =
                    AppScreen.record;
              },
            ),
            const SizedBox(height: 12),
            _CaptureChoice(
              icon: FontAwesomeIcons.cloudArrowUp,
              title: t('capture.uploadVideo'),
              subtitle: t('capture.uploadVideoSubtitle'),
              onTap: () {
                Navigator.pop(sheetContext);
                ref.read(currentScreenProvider.notifier).state =
                    AppScreen.upload;
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CaptureChoice extends StatelessWidget {
  const _CaptureChoice({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final FaIconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFF8FAFC),
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppBrandColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: FaIcon(icon, size: 18, color: AppBrandColors.primary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const FaIcon(
              FontAwesomeIcons.chevronRight,
              size: 12,
              color: Color(0xFF64748B),
            ),
          ],
        ),
      ),
    ),
  );
}

class _NavItem extends ConsumerWidget {
  const _NavItem({
    required this.icon,
    required this.labelKey,
    required this.active,
    required this.onTap,
  });

  final String icon;
  final String labelKey;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    final color = active ? AppBrandColors.primary : tokens.textMuted;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FaIcon(faIconMap[icon], size: 18, color: color),
          const SizedBox(height: 4),
          Text(
            I18nStrings.t(locale, labelKey),
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: active ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordFab extends StatelessWidget {
  const _RecordFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      // the interface: `-mt-8` (negative margin) pulls the FAB up over the nav bar.
      // Container.margin rejects negative values in Flutter, so use
      // Transform.translate instead — same visual result.
      child: Transform.translate(
        offset: const Offset(0, -32),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: AppBrandColors.gradientHeader,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Center(
            child: FaIcon(
              FontAwesomeIcons.video,
              color: Colors.white,
              size: 18,
            ),
          ),
        ),
      ),
    );
  }
}
