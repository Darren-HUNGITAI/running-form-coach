import 'package:running_form_coach/data/models/camera_direction.dart';
import 'package:running_form_coach/core/theme/theme.dart';
import 'package:running_form_coach/features/analyzing/analyzing_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('manual capture view sheet offers only three concrete choices', (
    tester,
  ) async {
    CaptureViewMode? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Scaffold(
          body: CaptureViewSelectionSheet(
            onSelected: (mode) => selected = mode,
          ),
        ),
      ),
    );

    expect(find.text('Select camera angle'), findsOneWidget);
    expect(find.text('Posterior View'), findsOneWidget);
    expect(find.text('Side View — Left'), findsOneWidget);
    expect(find.text('Side View — Right'), findsOneWidget);
    expect(find.text('Auto Detect'), findsNothing);

    await tester.tap(find.text('Side View — Left'));

    expect(selected, CaptureViewMode.sideLeft);
  });
}
