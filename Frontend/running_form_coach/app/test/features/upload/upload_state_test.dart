import 'package:running_form_coach/features/upload/upload_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a video longer than 30 seconds is ready to continue to trimming', () {
    const selectedVideo = UploadState(
      fileName: 'long-run.mp4',
      filePath: 'C:\\videos\\long-run.mp4',
      isProbingDuration: true,
    );

    final probedVideo = selectedVideo.withProbedDuration(
      const Duration(seconds: 45),
    );

    expect(probedVideo.durationError, isNull);
    expect(probedVideo.isReadyForTrim, isTrue);
  });

  test('a video shorter than 10 seconds cannot continue to trimming', () {
    const selectedVideo = UploadState(
      fileName: 'short-run.mp4',
      filePath: 'C:\\videos\\short-run.mp4',
      isProbingDuration: true,
    );

    final probedVideo = selectedVideo.withProbedDuration(
      const Duration(seconds: 9),
    );

    expect(probedVideo.durationError, UploadDurationError.tooShort);
    expect(probedVideo.isReadyForTrim, isFalse);
  });
}
