import 'package:running_form_coach/core/theme/theme.dart';
import 'package:running_form_coach/data/mock/sessions_mock.dart';
import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/features/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home header controls stay below the system safe area', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(800, 1000),
              padding: EdgeInsets.only(top: 44),
            ),
            child: HomeScreen(),
          ),
        ),
      ),
    );

    final settingsButton = find.byKey(const Key('home-header-settings-button'));
    expect(settingsButton, findsOneWidget);
    expect(tester.getTopLeft(settingsButton).dy, 56);
  });

  testWidgets('home shows only the three most recent real sessions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);

    const sessionsOldestFirst = [
      Session(
        viewType: 'side_right',
        date: '2026/08/01',
        time: '07:00',
        daysAgo: 3,
        score: 70,
        metrics: {},
      ),
      Session(
        viewType: 'side_right',
        date: '2026/08/02',
        time: '07:00',
        daysAgo: 2,
        score: 80,
        metrics: {},
      ),
      Session(
        viewType: 'side_right',
        date: '2026/08/03',
        time: '07:00',
        daysAgo: 1,
        score: 90,
        metrics: {},
      ),
      Session(
        viewType: 'side_right',
        date: '2026/08/04',
        time: '07:00',
        daysAgo: 0,
        score: 100,
        metrics: {},
      ),
    ];
    for (final session in sessionsOldestFirst) {
      container.read(sessionHistoryProvider.notifier).addSession(session);
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const HomeScreen(),
        ),
      ),
    );

    expect(find.text('2026/08/04 · 07:00'), findsOneWidget);
    expect(find.text('2026/08/03 · 07:00'), findsOneWidget);
    expect(find.text('2026/08/02 · 07:00'), findsOneWidget);
    expect(find.text('2026/08/01 · 07:00'), findsNothing);
  });
}
