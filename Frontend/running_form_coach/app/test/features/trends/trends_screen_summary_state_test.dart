import 'dart:async';

import 'package:running_form_coach/core/theme/theme.dart';
import 'package:running_form_coach/data/mock/sessions_mock.dart';
import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/data/services/api_client.dart';
import 'package:running_form_coach/features/trends/trends_controller.dart';
import 'package:running_form_coach/features/trends/trends_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'posterior score trend stays visible while metric summary loads or fails',
    (tester) async {
      final pending = Completer<TrendSummaryApiResult>();
      final container = ProviderContainer(
        overrides: [
          posteriorViewTrendSummaryProvider.overrideWith(
            (ref) => pending.future,
          ),
        ],
      );
      addTearDown(() {
        if (!pending.isCompleted) {
          pending.complete(
            const TrendSummaryApiResult(
              status: 'insufficient_data',
              viewType: 'rear',
              algorithmVersion: null,
              metrics: {},
            ),
          );
        }
        container.dispose();
      });
      container
          .read(sessionHistoryProvider.notifier)
          .addSession(
            const Session(
              viewType: 'rear',
              date: '2026/08/03',
              time: '10:00',
              daysAgo: 0,
              score: 88,
              metrics: {},
              formScore: SessionFormScore(
                status: 'ok',
                value: 88,
                scoreCoverage: 100,
                warnings: [],
                components: {},
                algorithmVersion: 'posterior-view-form-score-mvp-v0.1',
              ),
            ),
          );
      container.read(trendsTabProvider.notifier).state = TrendsTab.posterior;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const TrendsScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Form Reference Score Trend'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      pending.completeError(const ApiException('failed'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Form Reference Score Trend'), findsOneWidget);
      expect(find.text('Trend summary could not be loaded.'), findsOneWidget);
    },
  );
}
