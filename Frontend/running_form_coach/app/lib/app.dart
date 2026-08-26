import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/i18n/locale_provider.dart';
import 'l10n/generated/app_localizations.dart';
import 'core/theme/theme.dart';
import 'shared/navigation/app_shell.dart';

class RunningFormCoachApp extends ConsumerWidget {
  const RunningFormCoachApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp(
      title: 'Running Form Coach',
      locale: locale.flutterLocale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: const [Locale('en'), Locale('zh', 'TW')],
      debugShowCheckedModeBanner: false,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      home: const AppShell(),
    );
  }
}
