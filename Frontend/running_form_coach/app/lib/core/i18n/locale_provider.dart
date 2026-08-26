import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'i18n_strings.dart';

const _localePreferenceKey = 'running_form_coach_app_locale';

AppLocale appLocaleFromSystem(Locale locale) =>
    locale.languageCode.toLowerCase() == 'zh' ? AppLocale.zh : AppLocale.en;

Future<AppLocale> loadInitialAppLocale({Locale? systemLocale}) async {
  final preferences = await SharedPreferences.getInstance();
  final saved = preferences.getString(_localePreferenceKey);
  if (saved == AppLocale.zh.storageValue) return AppLocale.zh;
  if (saved == AppLocale.en.storageValue) return AppLocale.en;
  final deviceLocale = systemLocale ?? PlatformDispatcher.instance.locale;
  return appLocaleFromSystem(deviceLocale);
}

Future<void> persistAppLocale(AppLocale locale) async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.setString(_localePreferenceKey, locale.storageValue);
}

Future<void> setAppLocale(WidgetRef ref, AppLocale locale) async {
  ref.read(localeProvider.notifier).state = locale;
  await persistAppLocale(locale);
}

final localeProvider = StateProvider<AppLocale>((ref) {
  return appLocaleFromSystem(PlatformDispatcher.instance.locale);
});

/// Corresponds to the interface's `toggleDarkMode()` (adds/removes the `.dark`
/// class on `#phone-frame`).
final isDarkModeProvider = StateProvider<bool>((ref) => false);
