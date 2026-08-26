import 'dart:convert';
import 'dart:typed_data';

import 'package:running_form_coach/data/models/analysis_video.dart';
import 'package:running_form_coach/data/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('completed analysis and history reject unknown view types', () {
    expect(
      () => AnalysisApiResult.fromJson({
        'status': 'completed',
        'view_type': 'diagonal',
      }),
      throwsFormatException,
    );
    expect(
      () => HistoryApiItem.fromJson({
        'id': 1,
        'view_type': '',
        'metrics': <String, dynamic>{},
        'report_zh': '中文',
        'report_en': 'English',
      }),
      throwsFormatException,
    );
  });

  test('API errors preserve only stable codes and interpolation params', () {
    final error = ApiException.fromBody({
      'detail': {
        'code': 'analysis_invalid_facing',
        'params': {'view': 'side'},
      },
    }, fallbackCode: 'analysis_failed');

    expect(error.code, 'analysis_invalid_facing');
    expect(error.params, {'view': 'side'});
    expect(error.toString(), 'analysis_invalid_facing');
  });

  test('unknown analysis video status is preserved as unknown', () {
    final futureStatus = AnalysisApiResult.fromJson(<String, dynamic>{
      'status': 'completed',
      'view_type': 'rear',
      'analysis_video_status': 'future_status',
    });
    final missingStatus = AnalysisApiResult.fromJson(<String, dynamic>{
      'status': 'completed',
      'view_type': 'rear',
    });

    expect(futureStatus.analysisVideoStatus, AnalysisVideoStatus.unknown);
    expect(missingStatus.analysisVideoStatus, AnalysisVideoStatus.unknown);
  });

  test('analysis request carries the selected trim window', () async {
    SharedPreferences.setMockInitialValues({
      'running_form_coach_device_user_id': 'test-user',
    });
    final recordingClient = _RecordingClient();
    final api = ApiClient(client: recordingClient);
    addTearDown(api.dispose);

    final result = await api.analyze(
      videoPath: null,
      videoBytes: Uint8List.fromList([1, 2, 3]),
      view: 'side',
      facing: 'left',
      trimStartSeconds: 5,
      trimEndSeconds: 25,
    );

    final request = recordingClient.lastRequest;
    expect(request, isA<http.MultipartRequest>());
    final multipart = request! as http.MultipartRequest;
    expect(
      multipart.url,
      Uri.parse('https://api.example/api/analyze'),
    );
    expect(multipart.fields['trim_start_seconds'], '5.0');
    expect(multipart.fields['trim_end_seconds'], '25.0');
    expect(multipart.fields['facing'], 'left');
    expect(result.direction, 'Side View — Left');
    expect(result.reportZh, '繁體中文報告');
    expect(result.reportEn, 'English report');
    expect(
      result.analysisVideoUrl,
      Uri.parse(
        'https://api.example/api/analysis-videos/analysis-id',
      ),
    );
  });

  test('indeterminate auto response is a manual-selection workflow state', () {
    final result = AnalysisApiResult.fromJson({
      'status': 'needs_view_selection',
    });

    expect(result.requiresViewSelection, isTrue);
    expect(result.id, isNull);
    expect(result.metrics, isEmpty);
  });

  test(
    'history request uses the device identity and preserves record IDs',
    () async {
      SharedPreferences.setMockInitialValues({
        'running_form_coach_device_user_id': 'history-user',
      });
      final recordingClient = _HistoryClient();
      final api = ApiClient(client: recordingClient);
      addTearDown(api.dispose);

      final items = await api.fetchHistory();

      expect(recordingClient.lastRequest?.method, 'GET');
      expect(
        recordingClient.lastRequest?.url.path,
        '/api/history/history-user',
      );
      expect(items, hasLength(1));
      expect(items.single.id, 42);
      expect(items.single.viewType, 'side_right');
      expect(items.single.reportZh, '歷史中文報告');
      expect(items.single.reportEn, 'Historical English report');
      expect(items.single.analysisVideoStatus, AnalysisVideoStatus.available);
      expect(
        items.single.analysisVideoUrl,
        Uri.parse(
          'https://api.example/api/analysis-videos/history-video',
        ),
      );
      expect(
        items.single.analysisVideoExpiresAt,
        DateTime.utc(2026, 8, 4, 7, 9),
      );
      expect(items.single.metrics['膝關節屈曲度'], isA<Map>());
      expect(items.single.createdAt, DateTime.utc(2026, 8, 3, 7, 9));
    },
  );

  test(
    'legacy timestamp device identity rotates to an installation UUID',
    () async {
      SharedPreferences.setMockInitialValues({
        'running_form_coach_device_user_id': 'device-1785820000000000',
      });
      final recordingClient = _HistoryClient();
      final api = ApiClient(client: recordingClient);
      addTearDown(api.dispose);

      await api.fetchHistory();

      final installationId = recordingClient.lastRequest!.url.pathSegments.last;
      expect(
        installationId,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('running_form_coach_device_user_id'), installationId);
    },
  );

  test('side trend request preserves backend average and assessment', () async {
    SharedPreferences.setMockInitialValues({
      'running_form_coach_device_user_id': 'trend-user',
    });
    final recordingClient = _SideTrendClient();
    final api = ApiClient(client: recordingClient);
    addTearDown(api.dispose);

    final result = await api.fetchSideTrends(facing: 'right');

    expect(
      recordingClient.lastRequest?.url.path,
      '/api/trends/side/trend-user',
    );
    expect(recordingClient.lastRequest?.url.queryParameters['facing'], 'right');
    final knee = result.metrics['膝關節屈曲度']!;
    expect(knee.averageValue, 42.25);
    expect(knee.sampleCount, 2);
    expect(knee.assessmentTextZh, '位於參考範圍');
    expect(knee.points.map((point) => point.value), [41.5, 43.0]);
  });

  test('side trend point never turns a missing value into zero', () {
    expect(
      () => TrendSummaryPoint.fromJson(const {'value': null}),
      throwsFormatException,
    );
  });

  test(
    'posterior trend request preserves backend averages and advice',
    () async {
      SharedPreferences.setMockInitialValues({
        'running_form_coach_device_user_id': 'rear-trend-user',
      });
      final recordingClient = _PosteriorTrendClient();
      final api = ApiClient(client: recordingClient);
      addTearDown(api.dispose);

      final result = await api.fetchPosteriorTrends();

      expect(
        recordingClient.lastRequest?.url.path,
        '/api/trends/rear/rear-trend-user',
      );
      final pelvic = result.metrics['骨盆傾斜']!;
      expect(pelvic.averageValue, closeTo(7 / 3, 0.000001));
      expect(pelvic.averagePersistenceAboveAttention, closeTo(0.70, 0.000001));
      expect(pelvic.sampleCount, 3);
      expect(pelvic.assessment, 'moderate');
      expect(
        pelvic.interpretationTextZh,
        '平均骨盆下降為2.3°；但骨盆下降超過7.5°的跨步比例平均達70.0%，建議留意。',
      );
      expect(pelvic.adviceTextZh, contains('保持骨盆穩定'));
      expect(pelvic.points.map((point) => point.value), [1.0, 2.0, 4.0]);
    },
  );
}

class _RecordingClient extends http.BaseClient {
  http.BaseRequest? lastRequest;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    lastRequest = request;
    final body = jsonEncode({
      'id': 1,
      'status': 'completed',
      'view': 'side',
      'view_type': 'side_left',
      'direction': 'Side View — Left',
      'metrics': <String, dynamic>{},
      'report_zh': '繁體中文報告',
      'report_en': 'English report',
      'analysis_video_url': '/api/analysis-videos/analysis-id',
      'created_at': null,
    });
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

class _HistoryClient extends http.BaseClient {
  http.BaseRequest? lastRequest;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    lastRequest = request;
    final body = jsonEncode({
      'items': [
        {
          'id': 42,
          'user_id': 'history-user',
          'view_type': 'side_right',
          'metrics': {
            '膝關節屈曲度': {
              'status': 'ok',
              'value': 42.0,
              'algorithm_version': 'side-view-metrics-v1.0.0',
            },
          },
          'report_zh': '歷史中文報告',
          'report_en': 'Historical English report',
          'analysis_video_status': 'available',
          'analysis_video_url': '/api/analysis-videos/history-video',
          'analysis_video_expires_at': '2026-08-04T07:09:00Z',
          'created_at': '2026-08-03T07:09:00Z',
        },
      ],
    });
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

class _SideTrendClient extends http.BaseClient {
  http.BaseRequest? lastRequest;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    lastRequest = request;
    final body = jsonEncode({
      'status': 'ok',
      'view_type': 'side_right',
      'algorithm_version': 'side-view-metrics-v1.0.0',
      'metrics': {
        '膝關節屈曲度': {
          'status': 'ok',
          'average_value': 42.25,
          'sample_count': 2,
          'unit': 'degree',
          'algorithm_version': 'side-view-metrics-v1.0.0',
          'assessment': 'low',
          'assessment_text_zh': '位於參考範圍',
          'assessment_text_en': 'Within the reference range',
          'reference_text_zh': '參考35–55°',
          'reference_text_en': 'Reference: 35–55°',
          'points': [
            {
              'history_id': 1,
              'recorded_at': '2026-08-01T10:00:00Z',
              'value': 41.5,
            },
            {
              'history_id': 2,
              'recorded_at': '2026-08-02T10:00:00Z',
              'value': 43.0,
            },
            {
              'history_id': 3,
              'recorded_at': '2026-08-03T10:00:00Z',
              'value': null,
            },
            {
              'history_id': 4,
              'recorded_at': '2026-08-04T10:00:00Z',
              'value': 'not-a-number',
            },
          ],
        },
      },
    });
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

class _PosteriorTrendClient extends http.BaseClient {
  http.BaseRequest? lastRequest;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    lastRequest = request;
    final body = jsonEncode({
      'status': 'ok',
      'view_type': 'rear',
      'algorithm_versions': {'骨盆傾斜': '0.4.3', '軀幹旋轉': '0.4.2'},
      'metrics': {
        '骨盆傾斜': {
          'status': 'ok',
          'average_value': 7 / 3,
          'average_persistence_above_attention': 0.70,
          'sample_count': 3,
          'unit': 'degree',
          'algorithm_version': '0.4.3',
          'assessment': 'moderate',
          'assessment_text_zh': '稍微偏離，建議留意',
          'assessment_text_en': 'Slightly outside; worth noting',
          'interpretation_text_zh':
              '平均骨盆下降為2.3°；但骨盆下降超過7.5°的跨步比例平均達70.0%，建議留意。',
          'interpretation_text_en': 'The average warrants attention.',
          'reference_text_zh': '參考左右骨盆下降差≤3°。',
          'reference_text_en': 'Reference: pelvic drop difference ≤3°.',
          'advice_text_zh': '跑步時保持骨盆穩定，並維持放鬆步幅。',
          'advice_text_en': 'Keep the pelvis stable and the stride relaxed.',
          'points': [
            {
              'history_id': 1,
              'recorded_at': '2026-08-01T10:00:00Z',
              'value': 1.0,
              'persistence_above_attention': 0.80,
            },
            {
              'history_id': 2,
              'recorded_at': '2026-08-02T10:00:00Z',
              'value': 2.0,
              'persistence_above_attention': 0.70,
            },
            {
              'history_id': 3,
              'recorded_at': '2026-08-03T10:00:00Z',
              'value': 4.0,
              'persistence_above_attention': 0.60,
            },
          ],
        },
      },
    });
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}
