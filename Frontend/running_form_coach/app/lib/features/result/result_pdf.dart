import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/i18n/i18n_strings.dart';
import 'result_controller.dart';

const _regularFontAsset = 'assets/fonts/NotoSansTC-Regular.ttf';
const _boldFontAsset = 'assets/fonts/NotoSansTC-Bold.ttf';

Future<Uint8List> buildResultPdfBytes(ResultData data, AppLocale locale) async {
  String t(String key) => I18nStrings.t(locale, key);
  final regularData = await rootBundle.load(_regularFontAsset);
  final boldData = await rootBundle.load(_boldFontAsset);
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final theme = pw.ThemeData.withFont(base: regular, bold: bold);
  final doc = pw.Document();

  doc.addPage(
    pw.MultiPage(
      theme: theme,
      margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 30),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          '${context.pageNumber} / ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ),
      build: (context) => [
        pw.Text(
          t('result.title'),
          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          '${data.direction} - ${data.session.date}',
          style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey600),
        ),
        pw.SizedBox(height: 16),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColors.blue50,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Text(
            data.session.displayScore == null
                ? t(
                    data.session.formScore == null
                        ? 'result.measurementOnly'
                        : 'result.scoreUnavailable',
                  )
                : '${t('result.runningScore')}: ${data.session.displayScore} / 100',
            style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
          ),
        ),
        if (data.session.shouldDisplayScoreCoverage) ...[
          pw.SizedBox(height: 4),
          pw.Text(
            '${t('result.scoreCoverage')}: ${data.session.formScore!.scoreCoverage}%',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
        ],
        pw.SizedBox(height: 18),
        pw.Text(
          t('result.performanceMetrics'),
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.Table(
          columnWidths: const {
            0: pw.FlexColumnWidth(1.1),
            1: pw.FlexColumnWidth(0.7),
            2: pw.FlexColumnWidth(2.2),
          },
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                _cell(t('result.performanceMetrics'), bold: true),
                _cell(t('result.yourValue'), bold: true),
                _cell(t('result.measurementAssessment'), bold: true),
              ],
            ),
            for (final metric in data.metrics)
              pw.TableRow(
                children: [
                  _cell(metric.title(locale)),
                  _cell(
                    metric.displayValue(
                      insufficientLabel: t('status.insufficientData'),
                    ),
                  ),
                  _cell(_metricAssessment(metric, locale, t)),
                ],
              ),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Text(
          t(data.suggestionTitleKey),
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 5),
        pw.Text(data.suggestion, style: const pw.TextStyle(fontSize: 11)),
        pw.SizedBox(height: 18),
        pw.Divider(color: PdfColors.grey400),
        pw.SizedBox(height: 6),
        pw.Text(
          t('result.disclaimer'),
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ],
    ),
  );

  return doc.save();
}

Future<void> exportResultPdf(ResultData data, AppLocale locale) async {
  final bytes = await buildResultPdfBytes(data, locale);
  await Printing.layoutPdf(onLayout: (_) async => bytes);
}

String _metricAssessment(
  MetricResult metric,
  AppLocale locale,
  String Function(String) t,
) {
  var text = metric.interpretation(
    locale,
    unavailableLabel: t('result.assessmentUnavailable'),
  );
  final warnings = metric.detail?.warnings ?? const [];
  if (warnings.isNotEmpty) {
    text =
        '$text\n${t('result.warnings')}: '
        '${warnings.map((warning) => warning.text(locale)).join(' - ')}';
  }
  return text;
}

pw.Widget _cell(String text, {bool bold = false}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.all(6),
    child: pw.Text(
      text,
      style: pw.TextStyle(
        fontSize: 9,
        fontWeight: bold ? pw.FontWeight.bold : null,
      ),
    ),
  );
}
