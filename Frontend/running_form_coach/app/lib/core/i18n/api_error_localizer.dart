import '../../data/services/api_client.dart';
import 'i18n_strings.dart';

String localizeApiError(AppLocale locale, ApiException error) {
  final key = switch (error.code) {
    'analysis_video_missing' => 'error.analysisVideoMissing',
    'analysis_failed' => 'error.analysisFailed',
    'network_unavailable' => 'error.networkUnavailable',
    'backend_unavailable' => 'error.backendUnavailable',
    'connection_interrupted' => 'error.connectionInterrupted',
    'upload_interrupted' => 'error.uploadInterrupted',
    'analysis_timeout' => 'error.analysisTimeout',
    'invalid_response' => 'error.invalidResponse',
    'history_failed' => 'error.historyFailed',
    'history_timeout' => 'error.historyTimeout',
    'invalid_history_response' => 'error.invalidHistoryResponse',
    'trends_failed' => 'error.trendsFailed',
    'trends_timeout' => 'error.trendsTimeout',
    'invalid_trends_response' => 'error.invalidTrendsResponse',
    'chat_failed' || 'chat_service_unavailable' => 'error.chatFailed',
    'chat_timeout' => 'error.chatTimeout',
    'analysis_user_id_required' => 'error.analysisUserIdRequired',
    'analysis_video_required' => 'error.analysisVideoRequired',
    'analysis_invalid_view' => 'error.analysisInvalidView',
    'analysis_invalid_facing' => 'error.analysisInvalidFacing',
    'analysis_invalid_input' => 'error.analysisInvalidInput',
    'request_validation_failed' => 'error.analysisInvalidInput',
    'analysis_service_unavailable' => 'error.analysisServiceUnavailable',
    'analysis_video_not_found' => 'error.analysisVideoNotFound',
    'analysis_video_expired' => 'error.analysisVideoExpired',
    'analysis_video_unavailable' => 'error.analysisVideoUnavailable',
    _ => 'error.generic',
  };
  return I18nStrings.format(locale, key, error.params);
}
