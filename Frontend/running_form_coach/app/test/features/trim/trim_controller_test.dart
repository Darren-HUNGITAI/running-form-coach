import 'package:running_form_coach/features/trim/trim_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a long source video starts with a 30 second selection', () {
    final controller = TrimController();
    addTearDown(controller.dispose);

    controller.initialize(const Duration(seconds: 45));

    expect(controller.state.totalDuration, const Duration(seconds: 45));
    expect(controller.state.trimStart, Duration.zero);
    expect(controller.state.trimEnd, const Duration(seconds: 30));
    expect(controller.state.selectedLength, const Duration(seconds: 30));
  });

  test('trim handles keep the selected clip between 10 and 30 seconds', () {
    final controller = TrimController();
    addTearDown(controller.dispose);
    controller.initialize(const Duration(seconds: 45));

    controller.dragStart(const Duration(seconds: 25));
    expect(controller.state.selectedLength, const Duration(seconds: 10));

    controller.dragStart(Duration.zero);
    controller.dragEnd(const Duration(seconds: 45));
    expect(controller.state.selectedLength, const Duration(seconds: 30));
  });
}
