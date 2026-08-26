import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:running_form_coach/core/i18n/locale_provider.dart';
import 'package:running_form_coach/core/theme/theme.dart';
import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/features/result/result_screen.dart';
import 'package:running_form_coach/shared/navigation/result_params_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('result hides recommendations when no metric needs improvement', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localeProvider.overrideWith((ref) => AppLocale.en),
          resultParamsProvider.overrideWith(
            (ref) => const ResultParams(
              viewType: 'side_left',
              sessionOverride: Session(
                viewType: 'side_left',
                date: '2026/08/05',
                time: '10:00',
                daysAgo: 0,
                score: null,
                metrics: {},
              ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const ResultScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Recommended Videos'), findsNothing);
    expect(find.text('View All'), findsNothing);
  });
}
