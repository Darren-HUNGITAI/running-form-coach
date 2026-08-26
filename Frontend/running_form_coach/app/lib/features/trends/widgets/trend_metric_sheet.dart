import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/i18n/i18n_strings.dart';
import '../../../core/i18n/locale_provider.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/theme.dart';
import '../../../data/models/metric_def.dart';
import '../../../shared/widgets/fa_icon_map.dart';
import '../../../shared/widgets/line_chart.dart';
import '../../../shared/widgets/metric_tip_card.dart';
import '../trends_analytics.dart';
import '../trends_controller.dart';

/// Implements the interface's `#trend-metric-sheet` (lines ~1137-1182) —
/// like Result's metric detail sheet, but shows a trend line chart instead
/// of a static illustration image.
class TrendMetricSheet extends ConsumerWidget {
  const TrendMetricSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final index = ref.watch(trendsOpenMetricIndexProvider);
    final data = ref.watch(trendsDataProvider);

    if (index == null || index >= data.metrics.length) {
      return const SizedBox.shrink();
    }
    final trend = data.metrics[index];
    final def = trend.def;
    final isGood = trend.status == MetricStatus.good;
    final isMeasured = trend.status == MetricStatus.measured;
    final isInsufficient = trend.status == MetricStatus.insufficientData;
    final isPosteriorSummary =
        trend.summary != null && isPosteriorMetricDef(def);
    final tipTone = isPosteriorSummary
        ? switch (trend.status) {
            MetricStatus.good => MetricTipTone.good,
            MetricStatus.moderate => MetricTipTone.attention,
            MetricStatus.slightlyHigh => MetricTipTone.priority,
            MetricStatus.insufficientData => MetricTipTone.insufficient,
            MetricStatus.measured => null,
          }
        : null;
    final tipTitle = isPosteriorSummary
        ? switch (trend.status) {
            MetricStatus.slightlyHigh => t('status.priorityReview'),
            MetricStatus.insufficientData => t('status.insufficientData'),
            _ => null,
          }
        : null;
    final illusGradient = switch (trend.status) {
      MetricStatus.measured => AppStatusColors.illusMeasured,
      MetricStatus.good => AppStatusColors.illusGood,
      MetricStatus.moderate => AppStatusColors.illusModerate,
      MetricStatus.slightlyHigh => AppStatusColors.illusHigh,
      MetricStatus.insufficientData => AppStatusColors.illusModerate,
    };
    final hasCurrentValue =
        trend.currentValueAvailable && trend.values.isNotEmpty;
    final latest = hasCurrentValue ? trend.values.last : null;
    final previous = trend.values.length > 1
        ? trend.values[trend.values.length - 2]
        : latest;
    final improved =
        !isPosteriorSummary &&
        latest != null &&
        previous != null &&
        metricDistanceFromGood(latest, def) <=
            metricDistanceFromGood(previous, def);
    final trendColor = isPosteriorSummary
        ? switch (trend.status) {
            MetricStatus.good => AppStatusColors.tierGoodText,
            MetricStatus.moderate => AppStatusColors.tierFairText,
            MetricStatus.slightlyHigh => AppStatusColors.tierPoorText,
            MetricStatus.insufficientData => tokens.textMuted,
            MetricStatus.measured => AppBrandColors.primary,
          }
        : isInsufficient
        ? tokens.textMuted
        : isMeasured
        ? AppBrandColors.primary
        : improved
        ? const Color(0xFF059669)
        : const Color(0xFFDC2626);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () =>
                ref.read(trendsOpenMetricIndexProvider.notifier).state = null,
            child: Container(color: Colors.black.withValues(alpha: 0.4)),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.surfaceChip2,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: illusGradient,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: FaIcon(
                            faIconMap[def.illustration] ??
                                FontAwesomeIcons.personRunning,
                            size: 22,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trend.title(locale),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: tokens.ink,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              def.subtitle(locale),
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textMuted,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            ref
                                    .read(
                                      trendsOpenMetricIndexProvider.notifier,
                                    )
                                    .state =
                                null,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: tokens.surfaceChip,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: FaIcon(
                              FontAwesomeIcons.xmark,
                              size: 14,
                              color: tokens.textMuted2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tokens.surfaceAlt,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              if (trend.values.isNotEmpty)
                                SizedBox(
                                  height: 96,
                                  width: double.infinity,
                                  child: LineChart(
                                    values: trend.values,
                                    color: trendColor,
                                    endColor: trendColor,
                                  ),
                                )
                              else
                                SizedBox(
                                  height: 96,
                                  child: Center(
                                    child: Text(
                                      t('status.insufficientData'),
                                      style: TextStyle(color: tokens.textMuted),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    trend.firstDateLabel,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: tokens.textMuted,
                                    ),
                                  ),
                                  Text(
                                    trend.lastDateLabel,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: tokens.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: MetricStatBox(
                                tokens: tokens,
                                label: trend.summary == null
                                    ? t('result.yourValue')
                                    : locale == AppLocale.zh
                                    ? '${t('trends.average')}（${trend.sampleCount} ${t('trends.samples')}）'
                                    : '${t('trends.average')} (${trend.sampleCount} ${t('trends.samples')})',
                                value: trend.summary == null
                                    ? latest == null
                                          ? t('status.insufficientData')
                                          : formatMetricValue(latest, def) +
                                                def.unit
                                    : trend.displayAverage(
                                        insufficientLabel: t(
                                          'status.insufficientData',
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: trend.summary == null ? 1 : 2,
                              child: MetricStatBox(
                                tokens: tokens,
                                label: t(
                                  trend.summary != null
                                      ? 'result.measurementAssessment'
                                      : isPosteriorMetricDef(def)
                                      ? 'result.reviewLines'
                                      : 'result.algorithmOutput',
                                ),
                                value: trend.summary == null
                                    ? def.range
                                    : trend.interpretation(
                                        locale,
                                        unavailableLabel: t(
                                          'result.assessmentUnavailable',
                                        ),
                                      ),
                                valueFontSize: trend.summary == null ? 18 : 14,
                                valueFontWeight: trend.summary == null
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                valueTextAlign: trend.summary == null
                                    ? TextAlign.center
                                    : TextAlign.left,
                                horizontalPadding: trend.summary == null
                                    ? 0
                                    : 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          t('result.whatItMeans').toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: tokens.textMuted,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t('result.metricDescription'),
                          style: TextStyle(
                            fontSize: 13,
                            color: tokens.textMuted3,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (isMeasured)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tokens.primary50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: tokens.primary100),
                            ),
                            child: Text(
                              t('result.measurementTip'),
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textMuted3,
                                height: 1.4,
                              ),
                            ),
                          )
                        else
                          MetricTipCard(
                            tokens: tokens,
                            isGood: isGood,
                            tone: tipTone,
                            titleText: tipTitle,
                            tipText:
                                trend.advice(locale) ??
                                (isInsufficient
                                    ? t('result.insufficientTip')
                                    : t(
                                        isGood
                                            ? 'result.metricGoodTip'
                                            : 'result.metricReviewTip',
                                      )),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
