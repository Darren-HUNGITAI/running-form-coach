import 'dart:async';

import 'package:running_form_coach/features/result/widgets/analysis_visualization_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

void main() {
  late VideoPlayerPlatform previousPlatform;
  late _FakeVideoPlayerPlatform platform;

  setUp(() {
    previousPlatform = VideoPlayerPlatform.instance;
    platform = _FakeVideoPlayerPlatform();
    VideoPlayerPlatform.instance = platform;
  });

  tearDown(() {
    VideoPlayerPlatform.instance = previousPlatform;
  });

  testWidgets('hides the center control while the analysis video is playing', (
    tester,
  ) async {
    final url = Uri.parse('https://api.example/api/analysis-videos/test-id');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnalysisVisualizationPlayer(
            url: url,
            direction: 'Side View — Left',
            loadingLabel: 'Loading analysis video',
            playbackFailedLabel: 'Video could not be loaded or played',
            retryLabel: 'Retry',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(platform.dataSources.single.uri, url.toString());
    expect(find.text('0:14'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);

    await tester.tap(find.byKey(const Key('analysis-video-play-toggle')));
    await tester.pump();

    expect(platform.calls, contains('play'));
    expect(find.byIcon(Icons.pause), findsNothing);
    expect(find.byIcon(Icons.play_arrow), findsNothing);

    await tester.tap(find.byKey(const Key('analysis-video-play-toggle')));
    await tester.pump();

    expect(platform.calls, contains('pause'));
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
  });

  testWidgets(
    'available analysis video distinguishes playback failure and retries',
    (tester) async {
      platform.failNextCreate = true;
      final url = Uri.parse(
        'https://api.example/api/analysis-videos/available-video',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AnalysisVisualizationPlayer(
              url: url,
              direction: 'Side View — Left',
              loadingLabel: 'Loading analysis video',
              playbackFailedLabel: 'Video could not be loaded or played',
              retryLabel: 'Retry',
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Video could not be loaded or played'), findsOneWidget);
      expect(find.text('Analysis video unavailable'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Retry'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.text('0:14'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    },
  );
}

class _FakeVideoPlayerPlatform extends VideoPlayerPlatform {
  final calls = <String>[];
  final dataSources = <DataSource>[];
  final streams = <int, StreamController<VideoEvent>>{};
  var nextPlayerId = 0;
  var failNextCreate = false;

  @override
  Future<void> init() async {}

  @override
  Future<int?> create(DataSource dataSource) async {
    return _create(dataSource);
  }

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    return _create(options.dataSource);
  }

  int _create(DataSource dataSource) {
    if (failNextCreate) {
      failNextCreate = false;
      throw StateError('Native player rejected the video');
    }
    final playerId = nextPlayerId++;
    final stream = StreamController<VideoEvent>();
    streams[playerId] = stream;
    dataSources.add(dataSource);
    scheduleMicrotask(() {
      stream.add(
        VideoEvent(
          eventType: VideoEventType.initialized,
          size: const Size(160, 90),
          duration: const Duration(seconds: 14),
        ),
      );
    });
    return playerId;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => streams[playerId]!.stream;

  @override
  Future<void> dispose(int playerId) async {
    await streams.remove(playerId)?.close();
  }

  @override
  Future<void> play(int playerId) async {
    calls.add('play');
  }

  @override
  Future<void> pause(int playerId) async {
    calls.add('pause');
  }

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;

  @override
  Future<void> seekTo(int playerId, Duration position) async {}

  @override
  Widget buildView(int playerId) => const ColoredBox(color: Colors.black);
}
