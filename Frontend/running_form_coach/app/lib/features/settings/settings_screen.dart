import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/theme.dart';
import '../../data/models/nav_option.dart';
import '../../data/models/camera_direction.dart';
import '../../shared/navigation/app_shell.dart';
import '../../shared/navigation/nav_customization_provider.dart';
import '../../shared/settings/recording_defaults_provider.dart';
import '../../shared/settings/user_profile_provider.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/avatar_image.dart';
import '../help/help_controller.dart';
import 'settings_controller.dart';
import 'widgets/angle_sheet.dart';
import 'widgets/nav_customize_sheet.dart';

/// Implements the interface's `#screen-settings` (lines ~774-1001).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final profile = ref.watch(userProfileProvider);
    final defaults = ref.watch(recordingDefaultsProvider);
    final navSlots = ref.watch(navMiddleSlotsProvider);
    final analysisNotif = ref.watch(analysisCompleteNotifProvider);
    final isDark = ref.watch(isDarkModeProvider);
    final angleSheetOpen = ref.watch(angleSheetOpenProvider);
    final navSheetOpen = ref.watch(navCustomizeSheetOpenProvider);

    return Scaffold(
      backgroundColor: tokens.surfaceAlt,
      body: Stack(
        children: [
          Column(
            children: [
              SafeArea(
                bottom: false,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  color: tokens.surface,
                  child: Text(
                    t('settings.title'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: tokens.ink,
                    ),
                  ),
                ),
              ),
              Container(height: 1, color: tokens.borderLight),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Profile row
                      GestureDetector(
                        onTap: () =>
                            ref.read(currentScreenProvider.notifier).state =
                                AppScreen.profile,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          margin: const EdgeInsets.only(bottom: 24),
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: tokens.borderC),
                          ),
                          child: Row(
                            children: [
                              Stack(
                                children: [
                                  Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: tokens.primary50,
                                      shape: BoxShape.circle,
                                    ),
                                    child: ClipOval(
                                      child: AvatarImage(
                                        path: profile.avatarPath,
                                        iconSize: 26,
                                        iconColor: AppBrandColors.primary,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: AppBrandColors.primary,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: tokens.surface,
                                          width: 2,
                                        ),
                                      ),
                                      child: const Center(
                                        child: FaIcon(
                                          FontAwesomeIcons.camera,
                                          size: 10,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      profile.name,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: tokens.ink,
                                      ),
                                    ),
                                    Text(
                                      profile.email,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: tokens.textMuted,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              FaIcon(
                                FontAwesomeIcons.chevronRight,
                                size: 12,
                                color: tokens.borderC2,
                              ),
                            ],
                          ),
                        ),
                      ),

                      _SectionLabel(t('settings.recordingPrefs'), tokens),
                      _Card(
                        tokens: tokens,
                        children: [
                          GestureDetector(
                            onTap: () =>
                                ref
                                        .read(angleSheetOpenProvider.notifier)
                                        .state =
                                    true,
                            child: _Row(
                              tokens: tokens,
                              title: t('settings.defaultAngle'),
                              hint: t('settings.defaultAngleHint'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    defaults.viewMode.label(locale),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppBrandColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  FaIcon(
                                    FontAwesomeIcons.chevronRight,
                                    size: 11,
                                    color: tokens.borderC2,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _Divider(tokens),
                          _Row(
                            tokens: tokens,
                            title: t('settings.defaultRatio'),
                            trailing: _RatioSegment(defaults: defaults),
                          ),
                        ],
                      ),

                      _SectionLabel(t('settings.navBar'), tokens),
                      _Card(
                        tokens: tokens,
                        children: [
                          GestureDetector(
                            onTap: () => ref
                                .read(settingsActionsProvider)
                                .openNavCustomizeSheet(),
                            child: _Row(
                              tokens: tokens,
                              title: t('settings.navCustomize'),
                              hint: t('settings.navCustomizeHint'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    navSlots
                                        .map(
                                          (k) => t(
                                            quickActionNavDefs[k]!.labelKey,
                                          ),
                                        )
                                        .join(' · '),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppBrandColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  FaIcon(
                                    FontAwesomeIcons.chevronRight,
                                    size: 11,
                                    color: tokens.borderC2,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      _SectionLabel(t('settings.notifications'), tokens),
                      _Card(
                        tokens: tokens,
                        children: [
                          _Row(
                            tokens: tokens,
                            title: t('settings.analysisComplete'),
                            hint: t('settings.analysisCompleteHint'),
                            trailing: _ToggleSwitch(
                              value: analysisNotif,
                              onChanged: (v) =>
                                  ref
                                          .read(
                                            analysisCompleteNotifProvider
                                                .notifier,
                                          )
                                          .state =
                                      v,
                            ),
                          ),
                        ],
                      ),

                      _SectionLabel(t('settings.appPrefs'), tokens),
                      _Card(
                        tokens: tokens,
                        children: [
                          _Row(
                            tokens: tokens,
                            title: t('settings.language'),
                            trailing: _LanguageSegment(locale: locale),
                          ),
                          _Divider(tokens),
                          _Row(
                            tokens: tokens,
                            title: t('settings.darkMode'),
                            trailing: _ToggleSwitch(
                              value: isDark,
                              onChanged: (v) =>
                                  ref.read(isDarkModeProvider.notifier).state =
                                      v,
                            ),
                          ),
                        ],
                      ),

                      _SectionLabel(t('settings.supportAbout'), tokens),
                      _Card(
                        tokens: tokens,
                        children: [
                          GestureDetector(
                            onTap: () {
                              ref.read(helpTabProvider.notifier).state =
                                  HelpTab.guide;
                              ref.read(currentScreenProvider.notifier).state =
                                  AppScreen.help;
                            },
                            child: _Row(
                              tokens: tokens,
                              title: t('settings.contactSupport'),
                              trailing: FaIcon(
                                FontAwesomeIcons.chevronRight,
                                size: 11,
                                color: tokens.borderC2,
                              ),
                            ),
                          ),
                          _Divider(tokens),
                          GestureDetector(
                            onTap: () =>
                                ref.read(currentScreenProvider.notifier).state =
                                    AppScreen.terms,
                            child: _Row(
                              tokens: tokens,
                              title: t('settings.terms'),
                              trailing: FaIcon(
                                FontAwesomeIcons.chevronRight,
                                size: 11,
                                color: tokens.borderC2,
                              ),
                            ),
                          ),
                          _Divider(tokens),
                          GestureDetector(
                            onTap: () =>
                                ref.read(currentScreenProvider.notifier).state =
                                    AppScreen.privacy,
                            child: _Row(
                              tokens: tokens,
                              title: t('settings.privacy'),
                              trailing: FaIcon(
                                FontAwesomeIcons.chevronRight,
                                size: 11,
                                color: tokens.borderC2,
                              ),
                            ),
                          ),
                          _Divider(tokens),
                          _Row(
                            tokens: tokens,
                            title: t('settings.appVersion'),
                            trailing: Text(
                              'v1.0.0',
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const AppBottomNav(),
            ],
          ),
          if (angleSheetOpen) const AngleSheet(),
          if (navSheetOpen) const NavCustomizeSheet(),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, this.tokens);

  final String text;
  final AppColorTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: tokens.textMuted,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.tokens, required this.children});

  final AppColorTokens tokens;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderC),
      ),
      child: Column(children: children),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider(this.tokens);

  final AppColorTokens tokens;

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: tokens.borderLight);
}

class _Row extends StatelessWidget {
  const _Row({
    required this.tokens,
    required this.title,
    this.hint,
    required this.trailing,
  });

  final AppColorTokens tokens;
  final String title;
  final String? hint;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink,
                  ),
                ),
                if (hint != null)
                  Text(
                    hint!,
                    style: TextStyle(fontSize: 11, color: tokens.textMuted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}

class _ToggleSwitch extends StatelessWidget {
  const _ToggleSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 44,
        height: 24,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: value ? AppBrandColors.primary : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 150),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

class _RatioSegment extends ConsumerWidget {
  const _RatioSegment({required this.defaults});

  final RecordingDefaults defaults;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: tokens.surfaceChip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegOption(
            label: '9:16',
            active: defaults.ratio == '9:16',
            onTap: () =>
                ref.read(recordingDefaultsProvider.notifier).setRatio('9:16'),
          ),
          _SegOption(
            label: '16:9',
            active: defaults.ratio == '16:9',
            onTap: () =>
                ref.read(recordingDefaultsProvider.notifier).setRatio('16:9'),
          ),
        ],
      ),
    );
  }
}

class _LanguageSegment extends ConsumerWidget {
  const _LanguageSegment({required this.locale});

  final AppLocale locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    String t(String key) => I18nStrings.t(locale, key);
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: tokens.surfaceChip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegOption(
            label: t('settings.languageEnglish'),
            active: locale == AppLocale.en,
            onTap: () => setAppLocale(ref, AppLocale.en),
          ),
          _SegOption(
            label: t('settings.languageChinese'),
            active: locale == AppLocale.zh,
            onTap: () => setAppLocale(ref, AppLocale.zh),
          ),
        ],
      ),
    );
  }
}

class _SegOption extends StatelessWidget {
  const _SegOption({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: active ? tokens.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: active ? tokens.ink : tokens.textMuted2,
          ),
        ),
      ),
    );
  }
}
