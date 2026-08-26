import 'package:running_form_coach/features/record/record_attempt_policy.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('record attempt duration policy', () {
    test('accepts exactly 10 encoded seconds', () {
      expect(hasMinimumRecordDuration(recordMinimumDuration), isTrue);
    });

    test('discards an encoded clip shorter than 10 seconds', () {
      expect(
        hasMinimumRecordDuration(const Duration(seconds: 9, milliseconds: 999)),
        isFalse,
      );
    });
  });

  group('record attempt lifecycle policy', () {
    test('discards when the app becomes inactive or leaves the foreground', () {
      expect(
        discardsRecordingAttemptForLifecycle(AppLifecycleState.inactive),
        isTrue,
      );
      expect(
        discardsRecordingAttemptForLifecycle(AppLifecycleState.hidden),
        isTrue,
      );
      expect(
        discardsRecordingAttemptForLifecycle(AppLifecycleState.paused),
        isTrue,
      );
      expect(
        discardsRecordingAttemptForLifecycle(AppLifecycleState.detached),
        isTrue,
      );
    });

    test('does not discard on resume alone', () {
      expect(
        discardsRecordingAttemptForLifecycle(AppLifecycleState.resumed),
        isFalse,
      );
    });
  });
}
