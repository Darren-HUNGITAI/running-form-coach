import 'package:running_form_coach/data/mock/sessions_mock.dart';
import 'package:running_form_coach/data/models/analysis_video.dart';
import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/data/services/api_client.dart';
import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'history sync maps persisted sessions and deduplicates by backend ID',
    () async {
      final notifier = SessionHistoryNotifier(
        fetchHistory: () async => [
          _historyItem(2, DateTime.utc(2026, 8, 3, 7, 9), 42.0),
          _historyItem(1, DateTime.utc(2026, 8, 2, 7, 9), 40.0),
        ],
        now: () => DateTime.utc(2026, 8, 3, 8),
      );
      addTearDown(notifier.dispose);
      notifier.addSession(
        Session(
          historyId: 2,
          recordedAt: DateTime.utc(2026, 8, 3, 7, 9),
          viewType: 'side_right',
          date: '2026/08/03',
          time: '07:09',
          daysAgo: 0,
          score: 85,
          metrics: const {'kneeFlexion': 42.0},
        ),
      );

      await notifier.sync();

      expect(notifier.state.map((session) => session.historyId), [2, 1]);
      expect(notifier.state.first.viewType, 'side_right');
      expect(notifier.state.first.metrics['kneeFlexion'], 42.0);
      expect(notifier.state.first.report(AppLocale.zh), '歷史中文報告');
      expect(
        notifier.state.first.report(AppLocale.en),
        'Historical English report',
      );
      expect(
        notifier.state.first.analysisVideoStatus,
        AnalysisVideoStatus.available,
      );
      expect(
        notifier.state.first.analysisVideoUrl,
        Uri.parse('https://api.example/analysis-videos/2'),
      );
      expect(
        notifier.state.first.analysisVideoExpiresAt,
        DateTime.utc(2026, 8, 4, 7, 9),
      );
      expect(notifier.state.last.date, '2026/08/02');
    },
  );

  test('history sync failure retains the sessions already in memory', () async {
    final notifier = SessionHistoryNotifier(
      fetchHistory: () async => throw StateError('offline'),
    );
    addTearDown(notifier.dispose);
    const existing = Session(
      historyId: 9,
      viewType: 'side_left',
      date: '2026/08/03',
      time: '09:00',
      daysAgo: 0,
      score: 88,
      metrics: {'cadence': 172},
    );
    notifier.addSession(existing);
    final beforeSync = notifier.state;

    await expectLater(notifier.sync(), throwsStateError);

    expect(notifier.state, same(beforeSync));
    expect(notifier.state, [existing]);
  });
}

HistoryApiItem _historyItem(int id, DateTime createdAt, double kneeValue) {
  return HistoryApiItem(
    id: id,
    viewType: 'side_right',
    reportZh: '歷史中文報告',
    reportEn: 'Historical English report',
    createdAt: createdAt,
    analysisVideo: AnalysisVideoMetadata(
      status: AnalysisVideoStatus.available,
      url: Uri.parse('https://api.example/analysis-videos/$id'),
      expiresAt: DateTime.utc(2026, 8, 4, 7, 9),
    ),
    metrics: {
      '膝關節屈曲度': {
        'status': 'ok',
        'value': kneeValue,
        'unit': 'degree',
        'confidence': 0.9,
        'warnings': <String>[],
        'diagnostics': <String, dynamic>{},
        'algorithm_version': 'side-view-metrics-v1.0.0',
      },
      'form_score': {
        'status': 'ok',
        'value': 85.0,
        'score_coverage': 100,
        'warnings': <String>[],
        'components': <String, dynamic>{},
        'algorithm_version': 'side-view-form-score-mvp-v0.1',
      },
    },
  );
}
