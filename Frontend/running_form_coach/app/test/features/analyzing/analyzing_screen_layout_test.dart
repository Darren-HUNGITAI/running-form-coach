import 'package:running_form_coach/app.dart';
import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:running_form_coach/core/i18n/locale_provider.dart';
import 'package:running_form_coach/data/mock/sessions_mock.dart';
import 'package:running_form_coach/data/services/api_client.dart';
import 'package:running_form_coach/features/analyzing/analyzing_screen.dart';
import 'package:running_form_coach/features/trends/trends_controller.dart';
import 'package:running_form_coach/shared/navigation/app_shell.dart';
import 'package:running_form_coach/shared/widgets/score_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('analysis content stays centered in the app shell', (
    tester,
  ) async {
    const screenSize = Size(400, 800);
    await tester.binding.setSurfaceSize(screenSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localeProvider.overrideWith((ref) => AppLocale.zh),
          currentScreenProvider.overrideWith((ref) => AppScreen.analyzing),
          historySyncProvider.overrideWith((ref) async {}),
          sideViewTrendSummaryProvider.overrideWith(
            (ref, facing) async => TrendSummaryApiResult(
              status: 'insufficient_data',
              viewType: 'side_$facing',
              algorithmVersion: 'side-view-metrics-v1.0.0',
              metrics: const {},
            ),
          ),
        ],
        child: const RunningFormCoachApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final analyzingScreen = find.byType(AnalyzingScreen);
    final ring = find.descendant(
      of: analyzingScreen,
      matching: find.byType(ScoreRing),
    );
    final ringCenter = tester.getCenter(ring);
    final screenCenter = tester.getCenter(find.byType(AppShell));

    expect(ringCenter.dx, screenCenter.dx);
  });
}
