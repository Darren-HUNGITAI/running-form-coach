import 'package:running_form_coach/data/models/analysis_video.dart';
import 'package:running_form_coach/features/result/widgets/analysis_video_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('unknown analysis video status is not labeled unavailable', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AnalysisVideoPanel(
            metadata: AnalysisVideoMetadata(),
            direction: 'Posterior View',
            loadingLabel: 'Loading',
            unavailableLabel: 'Video unavailable',
            playbackFailedLabel: 'Device playback failed',
            retryLabel: 'Retry',
            unknownLabel: 'Video status could not be confirmed',
            expiredLabel: 'Video automatically deleted after 24 hours',
            expiresAtLabel: 'Deletes at {time}',
          ),
        ),
      ),
    );

    expect(find.text('Video status could not be confirmed'), findsOneWidget);
    expect(find.text('Video unavailable'), findsNothing);
  });

  testWidgets('expired analysis video explains the automatic deletion', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AnalysisVideoPanel(
            metadata: AnalysisVideoMetadata(
              status: AnalysisVideoStatus.expired,
            ),
            direction: 'Posterior View',
            loadingLabel: 'Loading',
            unavailableLabel: 'Video unavailable',
            playbackFailedLabel: 'Device playback failed',
            retryLabel: 'Retry',
            unknownLabel: 'Video status could not be confirmed',
            expiredLabel: 'Video automatically deleted after 24 hours',
            expiresAtLabel: 'Deletes at {time}',
          ),
        ),
      ),
    );

    expect(
      find.text('Video automatically deleted after 24 hours'),
      findsOneWidget,
    );
    expect(find.text('Video unavailable'), findsNothing);
    expect(find.byIcon(Icons.auto_delete_outlined), findsOneWidget);
  });

  testWidgets('available analysis video shows its local deletion time', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnalysisVideoPanel(
            metadata: AnalysisVideoMetadata(
              status: AnalysisVideoStatus.available,
              url: Uri.parse('https://api.example/analysis-videos/video-id'),
              expiresAt: DateTime(2026, 8, 5, 15, 30),
            ),
            direction: 'Posterior View',
            loadingLabel: 'Loading',
            unavailableLabel: 'Video unavailable',
            playbackFailedLabel: 'Device playback failed',
            retryLabel: 'Retry',
            unknownLabel: 'Video status could not be confirmed',
            expiredLabel: 'Video automatically deleted after 24 hours',
            expiresAtLabel: 'Deletes at {time}',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Deletes at 2026/08/05 15:30'), findsOneWidget);
    expect(find.byIcon(Icons.schedule_outlined), findsOneWidget);
  });
}
