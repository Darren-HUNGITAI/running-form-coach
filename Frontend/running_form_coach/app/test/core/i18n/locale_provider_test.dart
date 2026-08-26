import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:running_form_coach/core/i18n/locale_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('any Chinese system locale maps to Traditional Chinese Taiwan', () {
    expect(appLocaleFromSystem(const Locale('zh', 'TW')), AppLocale.zh);
    expect(appLocaleFromSystem(const Locale('zh', 'CN')), AppLocale.zh);
    expect(
      appLocaleFromSystem(
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      ),
      AppLocale.zh,
    );
    expect(appLocaleFromSystem(const Locale('ja', 'JP')), AppLocale.en);
  });

  test(
    'persisted user choice overrides the system locale on later launches',
    () async {
      SharedPreferences.setMockInitialValues({'running_form_coach_app_locale': 'en'});

      final locale = await loadInitialAppLocale(
        systemLocale: const Locale('zh', 'TW'),
      );

      expect(locale, AppLocale.en);
    },
  );

  test(
    'first launch follows the system locale and a choice can be persisted',
    () async {
      SharedPreferences.setMockInitialValues({});

      expect(
        await loadInitialAppLocale(systemLocale: const Locale('zh', 'HK')),
        AppLocale.zh,
      );
      await persistAppLocale(AppLocale.en);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getString('running_form_coach_app_locale'), 'en');
    },
  );
}
