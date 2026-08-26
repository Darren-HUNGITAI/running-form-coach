import 'dart:convert';
import 'dart:io';

import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('English and zh-TW ARB catalogs expose the same message contract', () {
    final english = _messages('lib/l10n/app_en.arb');
    final traditionalChinese = _messages('lib/l10n/app_zh_TW.arb');

    expect(traditionalChinese.keys.toSet(), english.keys.toSet());
    expect(english, isNotEmpty);
    expect(
      _placeholderContract('lib/l10n/app_zh_TW.arb'),
      _placeholderContract('lib/l10n/app_en.arb'),
    );
  });

  test(
    'runtime translations come from ARB without cross-language fallback',
    () {
      expect(I18nStrings.t(AppLocale.en, 'nav.home'), 'Home');
      expect(I18nStrings.t(AppLocale.zh, 'nav.home'), '首頁');
      expect(
        I18nStrings.t(AppLocale.en, 'settings.languageChinese'),
        '繁體中文',
      );
      expect(
        I18nStrings.t(AppLocale.zh, 'missing.product.copy'),
        '本地化內容暫時無法顯示。',
      );
      expect(
        I18nStrings.t(AppLocale.en, 'missing.product.copy'),
        'Localized content is temporarily unavailable.',
      );
    },
  );
}

Map<String, Map<String, String>> _placeholderContract(String path) {
  final decoded =
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  final placeholderPattern = RegExp(r'\{([A-Za-z][A-Za-z0-9_]*)\}');
  return {
    for (final entry in decoded.entries)
      if (!entry.key.startsWith('@') && entry.value is String)
        entry.key: {
          for (final match in placeholderPattern.allMatches(
            entry.value as String,
          ))
            match.group(1)!: _placeholderType(
              decoded,
              entry.key,
              match.group(1)!,
            ),
        },
  };
}

String _placeholderType(
  Map<String, dynamic> catalog,
  String messageKey,
  String placeholder,
) {
  final metadata = catalog['@$messageKey'];
  if (metadata is! Map<String, dynamic>) return 'Object';
  final placeholders = metadata['placeholders'];
  if (placeholders is! Map<String, dynamic>) return 'Object';
  final definition = placeholders[placeholder];
  if (definition is! Map<String, dynamic>) return 'Object';
  return definition['type'] is String ? definition['type'] as String : 'Object';
}

Map<String, dynamic> _messages(String path) {
  final decoded =
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  return Map<String, dynamic>.fromEntries(
    decoded.entries.where((entry) => !entry.key.startsWith('@')),
  );
}
