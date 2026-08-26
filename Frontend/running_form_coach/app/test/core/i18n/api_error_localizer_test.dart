import 'package:running_form_coach/core/i18n/api_error_localizer.dart';
import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:running_form_coach/data/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('known and unknown API errors render only in the current language', () {
    const known = ApiException('analysis_invalid_facing');
    const unknown = ApiException('provider_secret_error');

    expect(
      localizeApiError(AppLocale.en, known),
      'Select whether the runner faces left or right.',
    );
    expect(localizeApiError(AppLocale.zh, known), '請選擇跑者面向左方或右方。');
    expect(
      localizeApiError(AppLocale.en, unknown),
      'Something went wrong. Please try again.',
    );
    expect(localizeApiError(AppLocale.zh, unknown), '發生問題，請再試一次。');
  });

  test('every operational error code resolves in both languages', () {
    const codes = [
      'analysis_video_missing',
      'analysis_failed',
      'network_unavailable',
      'backend_unavailable',
      'connection_interrupted',
      'upload_interrupted',
      'analysis_timeout',
      'invalid_response',
      'history_failed',
      'history_timeout',
      'invalid_history_response',
      'trends_failed',
      'trends_timeout',
      'invalid_trends_response',
      'chat_failed',
      'chat_service_unavailable',
      'chat_timeout',
      'analysis_user_id_required',
      'analysis_video_required',
      'analysis_invalid_view',
      'analysis_invalid_facing',
      'analysis_invalid_input',
      'request_validation_failed',
      'analysis_service_unavailable',
      'analysis_video_not_found',
      'analysis_video_expired',
      'analysis_video_unavailable',
    ];

    for (final code in codes) {
      final error = ApiException(code);
      final english = localizeApiError(AppLocale.en, error);
      final chinese = localizeApiError(AppLocale.zh, error);
      expect(english, isNotEmpty, reason: code);
      expect(chinese, isNotEmpty, reason: code);
      expect(english, isNot(code), reason: code);
      expect(chinese, isNot(code), reason: code);
      expect(chinese, isNot(english), reason: code);
    }
  });

  test('PDF creation failures have locale-specific messages', () {
    expect(
      I18nStrings.t(AppLocale.en, 'error.pdfFailed'),
      'The PDF could not be created. Please try again.',
    );
    expect(I18nStrings.t(AppLocale.zh, 'error.pdfFailed'), '無法建立 PDF，請再試一次。');
  });

  test('structured error params are interpolated by the current locale', () {
    const error = ApiException(
      'analysis_invalid_view',
      params: {'view': 'diagonal'},
    );

    expect(
      localizeApiError(AppLocale.en, error),
      'The camera view "diagonal" is not supported.',
    );
    expect(localizeApiError(AppLocale.zh, error), '不支援攝影視角「diagonal」。');
  });
}
