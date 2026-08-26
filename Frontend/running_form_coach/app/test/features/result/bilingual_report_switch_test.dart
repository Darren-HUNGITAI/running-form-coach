import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:running_form_coach/core/i18n/locale_provider.dart';
import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/data/models/report_source.dart';
import 'package:running_form_coach/features/result/result_controller.dart';
import 'package:running_form_coach/shared/navigation/result_params_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'current app language selects the stored report without regeneration',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      const session = Session(
        viewType: 'side_left',
        date: '2026/08/04',
        time: '10:00',
        daysAgo: 0,
        score: null,
        metrics: {},
        reportZh: '繁體中文分析報告',
        reportEn: 'English analysis report',
      );
      container.read(resultParamsProvider.notifier).state = const ResultParams(
        viewType: 'side_left',
        sessionOverride: session,
        isHistorical: true,
      );

      container.read(localeProvider.notifier).state = AppLocale.zh;
      expect(container.read(resultDataProvider).suggestion, '繁體中文分析報告');

      container.read(localeProvider.notifier).state = AppLocale.en;
      expect(
        container.read(resultDataProvider).suggestion,
        'English analysis report',
      );
    },
  );

  test('fallback reports are labelled as system suggestions', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    const session = Session(
      viewType: 'rear',
      date: '2026/08/06',
      time: '10:00',
      daysAgo: 0,
      score: null,
      metrics: {},
      reportZh: '系統產生的建議',
      reportEn: 'System-generated suggestion',
      reportSource: ReportSource.fallback,
    );
    container.read(resultParamsProvider.notifier).state = const ResultParams(
      viewType: 'rear',
      sessionOverride: session,
      isHistorical: true,
    );

    expect(
      container.read(resultDataProvider).suggestionTitleKey,
      'result.systemSuggestion',
    );
  });
}
