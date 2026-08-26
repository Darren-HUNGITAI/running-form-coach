import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/theme.dart';
import '../../data/models/metric_def.dart';
import '../../data/models/score_tier.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/fa_icon_map.dart';
import '../../shared/widgets/line_chart.dart';
import '../../shared/widgets/retry_error_banner.dart';
import 'trends_analytics.dart';
import 'trends_controller.dart';
import 'widgets/trend_metric_sheet.dart';

/// Implements the interface's `#screen-trends` (lines ~1080-1184).
class TrendsScreen extends ConsumerWidget {
  const TrendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final tab = ref.watch(trendsTabProvider);
    final isLeft = ref.watch(trendsSideSubIsLeftProvider);
    final trendSummaryState = tab == TrendsTab.side
        ? ref.watch(sideViewTrendSummaryProvider(isLeft ? 'left' : 'right'))
        : ref.watch(posteriorViewTrendSummaryProvider);
    final data = ref.watch(trendsDataProvider);
    final openIndex = ref.watch(trendsOpenMetricIndexProvider);

    return Scaffold(
      backgroundColor: tokens.surfaceAlt,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  color: tokens.surface,
                  child: Text(
                    t('nav.trends'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: tokens.ink,
                    ),
                  ),
                ),
                Container(height: 1, color: tokens.borderLight),
                Expanded(
                  // ListView keeps each card and its touch target in the same
                  // scrollable coordinate system after the user scrolls.
                  child: ListView(
                    // 平板上即使內容接近可視高度，也要接受垂直拖曳手勢。
                    // 內容較短時仍接受拖曳手勢；較長時可正常捲動。
                    // 底部導覽列位於捲動區外，只保留正常的內容邊距。
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    // 內容較短時仍接受拖曳手勢；較長時可正常捲動。
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _TabSegment(tokens: tokens),
                          if (tab == TrendsTab.side) ...[
                            const SizedBox(height: 12),
                            const _SideSubRow(),
                          ],
                          const SizedBox(height: 16),
                          if (tab == TrendsTab.posterior &&
                              data.scores.isNotEmpty) ...[
                            _ScoreTrendCard(t: t, tokens: tokens, data: data),
                            const SizedBox(height: 16),
                          ],
                          if (trendSummaryState.isLoading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (trendSummaryState.hasError)
                            RetryErrorBanner(
                              tokens: tokens,
                              message: t('trends.loadError'),
                              retryLabel: t('common.retry'),
                              onRetry: () {
                                if (tab == TrendsTab.side) {
                                  ref.invalidate(
                                    sideViewTrendSummaryProvider(
                                      isLeft ? 'left' : 'right',
                                    ),
                                  );
                                } else {
                                  ref.invalidate(
                                    posteriorViewTrendSummaryProvider,
                                  );
                                }
                              },
                            )
                          else if (data.metrics.isEmpty && data.scores.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 32),
                              child: Center(
                                child: Text(
                                  t('trends.noData'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ),
                            )
                          else ...[
                            if (tab == TrendsTab.side &&
                                data.scores.isNotEmpty) ...[
                              _ScoreTrendCard(t: t, tokens: tokens, data: data),
                              const SizedBox(height: 16),
                            ],
                            for (var i = 0; i < data.metrics.length; i++) ...[
                              _TrendMetricRow(
                                tokens: tokens,
                                locale: locale,
                                trend: data.metrics[i],
                                index: i,
                              ),
                              if (i != data.metrics.length - 1)
                                const SizedBox(height: 10),
                            ],
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const AppBottomNav(),
              ],
            ),
          ),
          if (openIndex != null) const TrendMetricSheet(),
        ],
      ),
    );
  }
}

class _TabSegment extends ConsumerWidget {
  const _TabSegment({required this.tokens});

  final AppColorTokens tokens;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(trendsTabProvider);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: tokens.surfaceChip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabButton(
              label: t('history.sideView'),
              active: tab == TrendsTab.side,
              onTap: () =>
                  ref.read(trendsTabProvider.notifier).state = TrendsTab.side,
            ),
          ),
          Expanded(
            child: _TabButton(
              label: t('history.posteriorView'),
              active: tab == TrendsTab.posterior,
              onTap: () => ref.read(trendsTabProvider.notifier).state =
                  TrendsTab.posterior,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Material(
      color: active ? tokens.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      elevation: active ? 1 : 0,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 40,
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? tokens.ink : tokens.textMuted2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SideSubRow extends ConsumerWidget {
  const _SideSubRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final isLeft = ref.watch(trendsSideSubIsLeftProvider);
    return Row(
      children: [
        Expanded(
          child: _SubPill(
            label: t('trends.left'),
            active: isLeft,
            onTap: () =>
                ref.read(trendsSideSubIsLeftProvider.notifier).state = true,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SubPill(
            label: t('trends.right'),
            active: !isLeft,
            onTap: () =>
                ref.read(trendsSideSubIsLeftProvider.notifier).state = false,
          ),
        ),
      ],
    );
  }
}

class _SubPill extends StatelessWidget {
  const _SubPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Material(
      color: active ? AppBrandColors.primary : tokens.surfaceChip,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 36,
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : tokens.textMuted3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreTrendCard extends StatelessWidget {
  const _ScoreTrendCard({
    required this.t,
    required this.tokens,
    required this.data,
  });

  final String Function(String) t;
  final AppColorTokens tokens;
  final TrendsData data;

  @override
  Widget build(BuildContext context) {
    final delta = formatScoreDelta(data.scores.first, data.scores.last);
    final latestScoredSession = data.scoreSessions.last;
    final latestTier = getSessionScoreTier(latestScoredSession);
    final deltaColor = delta.up
        ? const Color(0xFF059669)
        : const Color(0xFFDC2626);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderC),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t('history.scoreTrend'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: tokens.ink,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FaIcon(
                    delta.up
                        ? FontAwesomeIcons.arrowTrendUp
                        : FontAwesomeIcons.arrowTrendDown,
                    size: 11,
                    color: deltaColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${delta.up ? '+' : ''}${delta.diff} pts',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: deltaColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Text(
            '${latestScoredSession.score}',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 112,
            width: double.infinity,
            child: LineChart(values: data.scores, endColor: latestTier.ring),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                data.scoreSessions.first.date,
                style: TextStyle(fontSize: 10, color: tokens.textMuted),
              ),
              Text(
                data.scoreSessions.last.date,
                style: TextStyle(fontSize: 10, color: tokens.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendMetricRow extends ConsumerWidget {
  const _TrendMetricRow({
    required this.tokens,
    required this.locale,
    required this.trend,
    required this.index,
  });

  final AppColorTokens tokens;
  final AppLocale locale;
  final TrendMetricTrend trend;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final def = trend.def;
    final (statusBg, statusText, illusGradient) = switch (trend.status) {
      MetricStatus.measured => (
        AppStatusColors.statusMeasuredBg,
        AppStatusColors.statusMeasuredText,
        AppStatusColors.illusMeasured,
      ),
      MetricStatus.good => (
        AppStatusColors.statusGoodBg,
        AppStatusColors.statusGoodText,
        AppStatusColors.illusGood,
      ),
      MetricStatus.moderate => (
        AppStatusColors.statusModerateBg,
        AppStatusColors.statusModerateText,
        AppStatusColors.illusModerate,
      ),
      MetricStatus.slightlyHigh => (
        AppStatusColors.statusHighBg,
        AppStatusColors.statusHighText,
        AppStatusColors.illusHigh,
      ),
      MetricStatus.insufficientData => (
        AppStatusColors.statusModerateBg,
        AppStatusColors.statusModerateText,
        AppStatusColors.illusModerate,
      ),
    };
    final hasCurrentValue =
        trend.currentValueAvailable && trend.values.isNotEmpty;
    final latest = hasCurrentValue ? trend.values.last : null;
    final previous = trend.values.length > 1
        ? trend.values[trend.values.length - 2]
        : latest;
    final delta = latest != null && previous != null
        ? formatMetricDelta(def, previous, latest)
        : null;
    final deltaColor = trend.status == MetricStatus.measured
        ? AppBrandColors.primary
        : delta?.improved == true
        ? const Color(0xFF059669)
        : const Color(0xFFDC2626);

    return GestureDetector(
      onTap: () =>
          ref.read(trendsOpenMetricIndexProvider.notifier).state = index,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.borderC),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: illusGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FaIcon(
                    faIconMap[def.illustration] ??
                        FontAwesomeIcons.personRunning,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    def.tag,
                    style: const TextStyle(
                      fontSize: 7,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                      letterSpacing: 1,
                    ),
                  ),
                ],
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
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: tokens.ink,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    def.subtitle(locale),
                    style: TextStyle(fontSize: 11, color: tokens.textMuted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (delta != null)
                  Row(
                    children: [
                      FaIcon(
                        delta.up
                            ? FontAwesomeIcons.arrowTrendUp
                            : FontAwesomeIcons.arrowTrendDown,
                        size: 12,
                        color: deltaColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        delta.diffDisplay,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: deltaColor,
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    I18nStrings.t(locale, 'status.insufficientData'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: tokens.textMuted,
                    ),
                  ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    I18nStrings.t(
                      locale,
                      metricStatusLabelKeyForDef(trend.status, def),
                    ),
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: statusText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            FaIcon(
              FontAwesomeIcons.chevronRight,
              size: 12,
              color: tokens.borderC2,
            ),
          ],
        ),
      ),
    );
  }
}
