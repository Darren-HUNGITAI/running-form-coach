import 'package:running_form_coach/data/models/camera_direction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('capture view modes expose one shared four-option contract', () {
    expect(captureViewModeOptions.map((option) => option.mode).toList(), const [
      CaptureViewMode.auto,
      CaptureViewMode.posterior,
      CaptureViewMode.sideLeft,
      CaptureViewMode.sideRight,
    ]);
  });

  test('capture view modes map to backend view and facing fields', () {
    expect(CaptureViewMode.auto.backendView, 'auto');
    expect(CaptureViewMode.auto.facing, isNull);
    expect(CaptureViewMode.posterior.backendView, 'rear');
    expect(CaptureViewMode.posterior.facing, isNull);
    expect(CaptureViewMode.sideLeft.backendView, 'side');
    expect(CaptureViewMode.sideLeft.facing, 'left');
    expect(CaptureViewMode.sideRight.backendView, 'side');
    expect(CaptureViewMode.sideRight.facing, 'right');
  });

  test('completed view types reject unknown or missing identifiers', () {
    expect(
      () => captureViewModeFromViewType('diagonal'),
      throwsFormatException,
    );
    expect(() => captureViewModeFromViewType(null), throwsFormatException);
  });
}
