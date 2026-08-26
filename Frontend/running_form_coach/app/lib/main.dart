import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/i18n/locale_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final initialLocale = await loadInitialAppLocale();
  runApp(
    ProviderScope(
      overrides: [localeProvider.overrideWith((ref) => initialLocale)],
      child: const RunningFormCoachApp(),
    ),
  );
}
