import 'package:running_form_coach/app.dart';
import 'package:running_form_coach/data/mock/sessions_mock.dart';
import 'package:running_form_coach/data/services/api_client.dart';
import 'package:running_form_coach/features/trends/trends_controller.dart';
import 'package:running_form_coach/shared/navigation/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app starts history sync and refreshes it on navigation', (
    tester,
  ) async {
    var historySyncCalls = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historySyncProvider.overrideWith((ref) async {
            historySyncCalls += 1;
          }),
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
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(AppShell), findsOneWidget);
    expect(historySyncCalls, 1);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppShell)),
    );
    container.read(currentScreenProvider.notifier).state = AppScreen.history;
    await tester.pump();
    expect(historySyncCalls, 2);

    container.read(currentScreenProvider.notifier).state = AppScreen.trends;
    await tester.pump();
    expect(historySyncCalls, 3);
  });
}
