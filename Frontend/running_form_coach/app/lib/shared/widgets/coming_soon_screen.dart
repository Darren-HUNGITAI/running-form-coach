import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/theme.dart';
import '../navigation/app_shell.dart';

/// Implements the interface's `#screen-terms` / `#screen-privacy` (lines
/// ~1046-1078) — both are the exact same "coming soon" placeholder with a
/// different title/icon.
class ComingSoonScreen extends ConsumerWidget {
  const ComingSoonScreen({required this.title, required this.icon, super.key});

  final String title;
  final FaIconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    return Scaffold(
      backgroundColor: tokens.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => ref.read(currentScreenProvider.notifier).state = AppScreen.settings,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(color: tokens.surfaceChip, shape: BoxShape.circle),
                      child: Center(child: FaIcon(FontAwesomeIcons.arrowLeft, size: 14, color: tokens.textMuted3)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: tokens.ink)),
                ],
              ),
            ),
            Container(height: 1, color: tokens.borderLight),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(color: tokens.primary50, borderRadius: BorderRadius.circular(16)),
                      child: Center(child: FaIcon(icon, size: 22, color: AppBrandColors.primary)),
                    ),
                    const SizedBox(height: 12),
                    Text(I18nStrings.t(locale, 'common.comingSoon'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: tokens.textMuted)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
