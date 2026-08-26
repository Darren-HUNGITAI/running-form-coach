import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/analysis_video.dart';
import '../models/camera_direction.dart';
import '../models/report_source.dart';
import 'api_url.dart';

// 影片分析包含上傳、姿態推論與 LLM 報告，需使用較長逾時。
// 否則後端已寫入分析紀錄時，前端會先顯示逾時失敗。
const _analysisRequestTimeout = Duration(minutes: 4);
const _requestTimeout = Duration(seconds: 90);

class ApiException implements Exception {
  const ApiException(this.code, {this.params = const {}});

  factory ApiException.fromBody(dynamic body, {required String fallbackCode}) {
    final payload = body is Map && body['detail'] is Map
        ? body['detail'] as Map
        : body;
    if (payload is Map && payload['code'] is String) {
      final rawParams = payload['params'];
      return ApiException(
        payload['code'] as String,
        params: rawParams is Map
            ? Map<String, Object?>.from(rawParams)
            : const {},
      );
    }
    return ApiException(fallbackCode);
  }

  final String code;
  final Map<String, Object?> params;

  @override
  String toString() => code;
}

class AnalysisApiResult {
  const AnalysisApiResult({
    this.status = 'completed',
    this.id,
    this.view,
    this.viewType,
    this.direction,
    this.metrics = const {},
    this.reportZh = '',
    this.reportEn = '',
    this.reportSource = ReportSource.unknown,
    this.reportFallbackReason,
    this.createdAt,
    this.analysisVideo = const AnalysisVideoMetadata(),
  });

  final String status;
  final int? id;
  final String? view;
  final String? viewType;
  final String? direction;
  final Map<String, dynamic> metrics;
  final String reportZh;
  final String reportEn;
  final ReportSource reportSource;
  final String? reportFallbackReason;
  final DateTime? createdAt;
  final AnalysisVideoMetadata analysisVideo;

  Uri? get analysisVideoUrl => analysisVideo.url;
  AnalysisVideoStatus get analysisVideoStatus => analysisVideo.status;
  DateTime? get analysisVideoExpiresAt => analysisVideo.expiresAt;

  bool get requiresViewSelection => status == 'needs_view_selection';

  factory AnalysisApiResult.fromJson(Map<String, dynamic> json) {
    final status = json['status'] as String? ?? 'completed';
    final viewType = json['view_type'] as String?;
    if (status == 'completed') captureViewModeFromViewType(viewType);
    return AnalysisApiResult(
      status: status,
      id: json['id'] as int?,
      view: json['view'] as String?,
      viewType: viewType,
      direction: json['direction'] as String?,
      metrics: json['metrics'] is Map
          ? Map<String, dynamic>.from(json['metrics'] as Map)
          : const {},
      reportZh: json['report_zh'] as String? ?? '',
      reportEn: json['report_en'] as String? ?? '',
      reportSource: ReportSource.fromApi(json['report_source']),
      reportFallbackReason: json['report_fallback_reason'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
      analysisVideo: AnalysisVideoMetadata.fromApi(
        json,
        resolveUrl: resolveApiUrl,
      ),
    );
  }
}

class HistoryApiItem {
  const HistoryApiItem({
    required this.id,
    required this.viewType,
    required this.metrics,
    required this.reportZh,
    required this.reportEn,
    required this.createdAt,
    this.reportSource = ReportSource.unknown,
    this.reportFallbackReason,
    this.analysisVideo = const AnalysisVideoMetadata(),
  });

  final int id;
  final String viewType;
  final Map<String, dynamic> metrics;
  final String reportZh;
  final String reportEn;
  final ReportSource reportSource;
  final String? reportFallbackReason;
  final DateTime? createdAt;
  final AnalysisVideoMetadata analysisVideo;

  AnalysisVideoStatus get analysisVideoStatus => analysisVideo.status;
  Uri? get analysisVideoUrl => analysisVideo.url;
  DateTime? get analysisVideoExpiresAt => analysisVideo.expiresAt;

  factory HistoryApiItem.fromJson(Map<String, dynamic> json) {
    final viewType = json['view_type'] as String?;
    captureViewModeFromViewType(viewType);
    return HistoryApiItem(
      id: json['id'] is int ? json['id'] as int : 0,
      viewType: viewType!,
      metrics: json['metrics'] is Map
          ? Map<String, dynamic>.from(json['metrics'] as Map)
          : const {},
      reportZh: json['report_zh'] as String? ?? '',
      reportEn: json['report_en'] as String? ?? '',
      reportSource: ReportSource.fromApi(json['report_source']),
      reportFallbackReason: json['report_fallback_reason'] as String?,
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      analysisVideo: AnalysisVideoMetadata.fromApi(
        json,
        resolveUrl: resolveApiUrl,
      ),
    );
  }
}

class TrendSummaryPoint {
  const TrendSummaryPoint({
    required this.historyId,
    required this.recordedAt,
    required this.value,
    this.persistenceAboveAttention,
  });

  final int? historyId;
  final DateTime? recordedAt;
  final double value;
  final double? persistenceAboveAttention;

  factory TrendSummaryPoint.fromJson(Map<dynamic, dynamic> json) {
    final rawValue = json['value'];
    if (rawValue is! num || !rawValue.toDouble().isFinite) {
      throw const FormatException('Trend summary point value must be finite.');
    }
    return TrendSummaryPoint(
      historyId: json['history_id'] is int ? json['history_id'] as int : null,
      recordedAt: json['recorded_at'] is String
          ? DateTime.tryParse(json['recorded_at'] as String)
          : null,
      value: rawValue.toDouble(),
      persistenceAboveAttention: json['persistence_above_attention'] is num
          ? (json['persistence_above_attention'] as num).toDouble()
          : null,
    );
  }
}

class TrendMetricSummary {
  const TrendMetricSummary({
    required this.status,
    required this.averageValue,
    required this.sampleCount,
    required this.unit,
    required this.algorithmVersion,
    required this.assessment,
    required this.assessmentTextZh,
    required this.assessmentTextEn,
    required this.referenceTextZh,
    required this.referenceTextEn,
    required this.points,
    this.averagePersistenceAboveAttention,
    this.interpretationTextZh,
    this.interpretationTextEn,
    this.adviceTextZh,
    this.adviceTextEn,
  });

  final String status;
  final double? averageValue;
  final int sampleCount;
  final String unit;
  final String? algorithmVersion;
  final String? assessment;
  final String? assessmentTextZh;
  final String? assessmentTextEn;
  final String? referenceTextZh;
  final String? referenceTextEn;
  final List<TrendSummaryPoint> points;
  final double? averagePersistenceAboveAttention;
  final String? interpretationTextZh;
  final String? interpretationTextEn;
  final String? adviceTextZh;
  final String? adviceTextEn;

  bool get isAvailable => status == 'ok' && averageValue != null;

  factory TrendMetricSummary.fromJson(Map<dynamic, dynamic> json) {
    final rawAverage = json['average_value'];
    final rawPoints = json['points'];
    return TrendMetricSummary(
      status: json['status'] as String? ?? 'insufficient_data',
      averageValue: rawAverage is num ? rawAverage.toDouble() : null,
      sampleCount: json['sample_count'] is num
          ? (json['sample_count'] as num).round()
          : 0,
      unit: json['unit'] as String? ?? '',
      algorithmVersion: json['algorithm_version'] as String?,
      assessment: json['assessment'] as String?,
      assessmentTextZh: json['assessment_text_zh'] as String?,
      assessmentTextEn: json['assessment_text_en'] as String?,
      referenceTextZh: json['reference_text_zh'] as String?,
      referenceTextEn: json['reference_text_en'] as String?,
      averagePersistenceAboveAttention:
          json['average_persistence_above_attention'] is num
          ? (json['average_persistence_above_attention'] as num).toDouble()
          : null,
      interpretationTextZh: json['interpretation_text_zh'] as String?,
      interpretationTextEn: json['interpretation_text_en'] as String?,
      adviceTextZh: json['advice_text_zh'] as String?,
      adviceTextEn: json['advice_text_en'] as String?,
      points: rawPoints is List
          ? rawPoints
                .whereType<Map>()
                .where((point) {
                  final value = point['value'];
                  return value is num && value.toDouble().isFinite;
                })
                .map(TrendSummaryPoint.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

class TrendSummaryApiResult {
  const TrendSummaryApiResult({
    required this.status,
    required this.viewType,
    required this.algorithmVersion,
    required this.metrics,
  });

  final String status;
  final String viewType;
  final String? algorithmVersion;
  final Map<String, TrendMetricSummary> metrics;

  factory TrendSummaryApiResult.fromJson(Map<String, dynamic> json) {
    final rawMetrics = json['metrics'];
    return TrendSummaryApiResult(
      status: json['status'] as String? ?? 'insufficient_data',
      viewType: json['view_type'] as String? ?? '',
      algorithmVersion: json['algorithm_version'] as String?,
      metrics: rawMetrics is Map
          ? {
              for (final entry in rawMetrics.entries)
                if (entry.key is String && entry.value is Map)
                  entry.key as String: TrendMetricSummary.fromJson(
                    entry.value as Map,
                  ),
            }
          : const {},
    );
  }
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<AnalysisApiResult> analyze({
    required String? videoPath,
    Uint8List? videoBytes,
    required String view,
    String? facing,
    required double trimStartSeconds,
    required double trimEndSeconds,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$apiBaseUrl/api/analyze'),
      );
      request.fields['view'] = view;
      if (facing != null) request.fields['facing'] = facing;
      request.fields['user_id'] = await _appInstallationId();
      request.fields['trim_start_seconds'] = trimStartSeconds.toString();
      request.fields['trim_end_seconds'] = trimEndSeconds.toString();
      // 瀏覽器只有 blob URL，不能用 fromPath 讀取；優先使用上傳頁保存的
      // bytes，讓 Chrome 與手機端均可走相同的 FastAPI multipart API。
      if (videoBytes != null && videoBytes.isNotEmpty) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'video',
            videoBytes,
            filename: 'running-video.mp4',
          ),
        );
      } else if (videoPath != null) {
        request.files.add(
          await http.MultipartFile.fromPath('video', videoPath),
        );
      } else {
        throw const ApiException('analysis_video_missing');
      }

      final streamed = await _client
          .send(request)
          .timeout(_analysisRequestTimeout);
      final response = await http.Response.fromStream(
        streamed,
      ).timeout(_analysisRequestTimeout);
      final body = _decodeJson(response);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException.fromBody(body, fallbackCode: 'analysis_failed');
      }
      return AnalysisApiResult.fromJson(body as Map<String, dynamic>);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException('network_unavailable');
    } on http.ClientException {
      throw const ApiException('backend_unavailable');
    } on HttpException {
      throw const ApiException('upload_interrupted');
    } on TimeoutException {
      throw const ApiException('analysis_timeout');
    } on FormatException {
      throw const ApiException('invalid_response');
    }
  }

  Future<List<HistoryApiItem>> fetchHistory() async {
    try {
      final userId = await _appInstallationId();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/api/history/${Uri.encodeComponent(userId)}'),
          )
          .timeout(_requestTimeout);
      final body = _decodeJson(response);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException.fromBody(body, fallbackCode: 'history_failed');
      }
      final items = body is Map ? body['items'] : null;
      if (items is! List) throw const FormatException();
      return items
          .whereType<Map>()
          .map(
            (item) => HistoryApiItem.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(growable: false);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException('network_unavailable');
    } on http.ClientException {
      throw const ApiException('backend_unavailable');
    } on HttpException {
      throw const ApiException('connection_interrupted');
    } on TimeoutException {
      throw const ApiException('history_timeout');
    } on FormatException {
      throw const ApiException('invalid_history_response');
    }
  }

  Future<TrendSummaryApiResult> fetchSideTrends({
    required String facing,
  }) async {
    if (facing != 'left' && facing != 'right') {
      throw ArgumentError.value(facing, 'facing', 'must be left or right');
    }
    return _fetchTrendSummary((userId) {
      return Uri.parse(
        '$apiBaseUrl/api/trends/side/${Uri.encodeComponent(userId)}',
      ).replace(queryParameters: {'facing': facing});
    });
  }

  Future<TrendSummaryApiResult> fetchPosteriorTrends() {
    return _fetchTrendSummary((userId) {
      return Uri.parse(
        '$apiBaseUrl/api/trends/rear/${Uri.encodeComponent(userId)}',
      );
    });
  }

  Future<TrendSummaryApiResult> _fetchTrendSummary(
    Uri Function(String userId) buildUri,
  ) async {
    try {
      final userId = await _appInstallationId();
      final uri = buildUri(userId);
      final response = await _client.get(uri).timeout(_requestTimeout);
      final body = _decodeJson(response);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException.fromBody(body, fallbackCode: 'trends_failed');
      }
      if (body is! Map) throw const FormatException();
      return TrendSummaryApiResult.fromJson(Map<String, dynamic>.from(body));
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException('network_unavailable');
    } on http.ClientException {
      throw const ApiException('backend_unavailable');
    } on HttpException {
      throw const ApiException('connection_interrupted');
    } on TimeoutException {
      throw const ApiException('trends_timeout');
    } on FormatException {
      throw const ApiException('invalid_trends_response');
    }
  }

  Future<String> chat(
    List<Map<String, String>> messages, {
    required String language,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/api/chat'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'messages': messages, 'language': language}),
          )
          .timeout(_requestTimeout);
      final body = _decodeJson(response);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException.fromBody(body, fallbackCode: 'chat_failed');
      }
      return body['reply'] as String;
    } on SocketException {
      throw const ApiException('network_unavailable');
    } on TimeoutException {
      throw const ApiException('chat_timeout');
    } on FormatException {
      throw const ApiException('invalid_response');
    }
  }

  dynamic _decodeJson(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes));

  Future<String> _appInstallationId() async {
    const key = 'running_form_coach_device_user_id';
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(key);
    if (existing != null && !existing.startsWith('device-')) return existing;
    final id = _newInstallationId();
    await prefs.setString(key, id);
    return id;
  }

  void dispose() => _client.close();
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ref.onDispose(client.dispose);
  return client;
});

String _newInstallationId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-'
      '${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-'
      '${hex.substring(20)}';
}
