import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/i18n/i18n_strings.dart';
import '../../../core/i18n/locale_provider.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/theme.dart';
import '../../../data/models/metric_def.dart';
import '../../../shared/widgets/fa_icon_map.dart';
import '../../../shared/widgets/metric_tip_card.dart';
import '../result_controller.dart';

/// Bottom sheet showing a metric's value, interpretation, and guidance.
class MetricDetailSheet extends ConsumerWidget {
  const MetricDetailSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final index = ref.watch(resultOpenMetricIndexProvider);
    final data = ref.watch(resultDataProvider);

    if (index == null || index >= data.metrics.length) {
      return const SizedBox.shrink();
    }
    final m = data.metrics[index];
    final def = m.def;
    final isGood = m.status == MetricStatus.good;
    final isMeasured = m.status == MetricStatus.measured;
    final isInsufficient = m.status == MetricStatus.insufficientData;
    final illusGradient = switch (m.status) {
      MetricStatus.measured => AppStatusColors.illusMeasured,
      MetricStatus.good => AppStatusColors.illusGood,
      MetricStatus.moderate => AppStatusColors.illusModerate,
      MetricStatus.slightlyHigh => AppStatusColors.illusHigh,
      MetricStatus.insufficientData => AppStatusColors.illusModerate,
    };

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () =>
                ref.read(resultOpenMetricIndexProvider.notifier).state = null,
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
                              m.title(locale),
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
                                      resultOpenMetricIndexProvider.notifier,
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
                          height: 160,
                          decoration: BoxDecoration(
                            gradient: illusGradient,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: FaIcon(
                              faIconMap[def.illustration] ??
                                  FontAwesomeIcons.personRunning,
                              size: 64,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: MetricStatBox(
                                tokens: tokens,
                                label: t('result.yourValue'),
                                value: m.displayValue(
                                  insufficientLabel: t(
                                    'status.insufficientData',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: data.isPosterior ? 1 : 2,
                              child: MetricStatBox(
                                tokens: tokens,
                                label: t('result.measurementAssessment'),
                                value: m.interpretation(
                                  locale,
                                  unavailableLabel: t(
                                    'result.assessmentUnavailable',
                                  ),
                                ),
                                valueFontSize: 14,
                                valueFontWeight: FontWeight.w600,
                                valueTextAlign: TextAlign.left,
                                horizontalPadding: 12,
                              ),
                            ),
                          ],
                        ),
                        if (m.detail != null) ...[
                          const SizedBox(height: 12),
                          MetricStatBox(
                            tokens: tokens,
                            label: t('result.confidence'),
                            value:
                                '${(m.detail!.confidence * 100).toStringAsFixed(0)}%',
                          ),
                          if (m.detail!.algorithmVersion != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              '${t('result.algorithmVersion')}: ${m.detail!.algorithmVersion}',
                              style: TextStyle(
                                fontSize: 11,
                                color: tokens.textMuted3,
                              ),
                            ),
                          ],
                          if (m.detail!.warnings.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              '${t('result.warnings')}: ${m.detail!.warnings.map((warning) => warning.text(locale)).join(' · ')}',
                              style: TextStyle(
                                fontSize: 11,
                                color: tokens.textMuted3,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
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
                            tipText: isInsufficient
                                ? t('result.insufficientTip')
                                : t(
                                    isGood
                                        ? 'result.metricGoodTip'
                                        : 'result.metricReviewTip',
                                  ),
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
