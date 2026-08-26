import 'dart:io';

import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:running_form_coach/data/mock/metric_defs_mock.dart';
import 'package:running_form_coach/data/models/analysis_video.dart';
import 'package:running_form_coach/data/models/metric_def.dart';
import 'package:running_form_coach/data/models/score_tier.dart';
import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/features/result/result_controller.dart';
import 'package:running_form_coach/features/result/result_pdf.dart';
import 'package:running_form_coach/shared/navigation/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'bilingual PDFs use the stored report selected at export time',
    () async {
      final dataZh = _representativeData(AppLocale.zh);
      final dataEn = _representativeData(AppLocale.en);

      final zhBytes = await buildResultPdfBytes(dataZh, AppLocale.zh);
      final enBytes = await buildResultPdfBytes(dataEn, AppLocale.en);

      expect(zhBytes.sublist(0, 4), [0x25, 0x50, 0x44, 0x46]);
      expect(enBytes.sublist(0, 4), [0x25, 0x50, 0x44, 0x46]);
      expect(zhBytes.length, greaterThan(5000));
      expect(enBytes.length, greaterThan(5000));
      expect(dataZh.suggestion, contains('中文報告'));
      expect(dataEn.suggestion, contains('English report'));

      final configuredOutput = Platform.environment['PDF_QA_OUTPUT_DIR'];
      final output =
          configuredOutput == null
                ? Directory.systemTemp.createTempSync(
                    'running-form-coach-pdf-test-',
                  )
                : Directory(configuredOutput)
            ..createSync(recursive: true);
      if (configuredOutput == null) {
        addTearDown(() => output.deleteSync(recursive: true));
      }
      final zhPdf = File('${output.path}/bilingual-result-zh-TW.pdf')
        ..writeAsBytesSync(zhBytes);
      final enPdf = File('${output.path}/bilingual-result-en.pdf')
        ..writeAsBytesSync(enBytes);

      final configuredPython = Platform.environment['PDF_QA_PYTHON'];
      final qaPython = configuredPython == null || configuredPython.isEmpty
          ? (Platform.isWindows ? 'python' : 'python3')
          : configuredPython;
      final result = await Process.run(qaPython, [
        '../../../tools/verify_bilingual_result_pdfs.py',
        '--zh',
        zhPdf.path,
        '--en',
        enPdf.path,
        '--render-dir',
        '${output.path}/rendered',
      ]);
      expect(
        result.exitCode,
        0,
        reason: '${result.stdout}\n${result.stderr}',
      );
    },
  );
}

ResultData _representativeData(AppLocale locale) {
  final component = SessionFormScoreComponent(
    status: 'ok',
    assessment: 'reference',
    score: 70,
    weight: 0.3,
    assessmentTextZh: '本次量測已完成',
    assessmentTextEn: 'This measurement is available',
    referenceTextZh: '請搭配分析影片解讀',
    referenceTextEn: 'Review it with the analysis video',
  );
  final detail = SessionMetric(
    value: 42.5,
    status: SessionMetricStatus.measured,
    unit: 'degree',
    confidence: 0.91,
    warnings: const [
      BilingualWarning(
        code: 'limited_samples',
        textZh: '可用步態週期較少。',
        textEn: 'Few gait cycles were available.',
        params: {},
      ),
    ],
    diagnostics: const {},
    algorithmVersion: 'test-v1',
    nameZh: '膝關節屈曲度',
    nameEn: 'Knee Flexion',
  );
  final formScore = SessionFormScore(
    status: 'ok',
    value: 82,
    scoreCoverage: 100,
    warnings: const [],
    components: {'膝關節屈曲度': component},
    algorithmVersion: 'test-v1',
  );
  final session = Session(
    viewType: 'side_left',
    date: '2026-08-04',
    time: '10:00',
    daysAgo: 0,
    score: 82,
    metrics: const {'kneeFlexion': 42.5},
    metricDetails: {'kneeFlexion': detail},
    formScore: formScore,
    reportZh: '中文報告：本次步頻與膝關節量測已完成。',
    reportEn: 'English report: cadence and knee measurements are available.',
  );
  final metric = MetricResult(
    def: sideMetricDefs.first,
    value: 42.5,
    status: MetricStatus.measured,
    referenceText: 'unused',
    detail: detail,
    scoreComponent: component,
  );
  return ResultData(
    session: session,
    direction: session.directionLabel(locale),
    isHistorical: true,
    returnScreen: AppScreen.history,
    defs: [sideMetricDefs.first],
    metrics: [metric],
    tier: getSessionScoreTier(session),
    suggestion: session.report(locale),
    analysisVideo: const AnalysisVideoMetadata(),
  );
}
