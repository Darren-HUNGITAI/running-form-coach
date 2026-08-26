import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/theme.dart';
import '../../data/mock/sessions_mock.dart';
import '../../data/models/metric_def.dart';
import '../../shared/navigation/app_shell.dart';
import '../../shared/widgets/fa_icon_map.dart';
import '../../shared/widgets/score_ring.dart';
import 'result_controller.dart';
import 'result_pdf.dart';
import 'widgets/analysis_video_panel.dart';
import 'widgets/metric_detail_sheet.dart';
import 'widgets/recommended_videos_section.dart';

/// Implements the interface's `#screen-result` (lines ~618-772).
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AppScreen>(currentScreenProvider, (previous, next) {
      if (next == AppScreen.result && previous != AppScreen.result) {
        ref.read(resultOpenMetricIndexProvider.notifier).state = null;
      }
    });

    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final data = ref.watch(resultDataProvider);
    final openMetricIndex = ref.watch(resultOpenMetricIndexProvider);

    return Scaffold(
      backgroundColor: tokens.surface,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () =>
                            ref.read(currentScreenProvider.notifier).state =
                                data.returnScreen,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: tokens.surfaceChip,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: FaIcon(
                              FontAwesomeIcons.arrowLeft,
                              size: 14,
                              color: tokens.textMuted3,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t('result.title'),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: tokens.ink,
                              ),
                            ),
                            Text(
                              '${data.direction} · ${data.session.date}',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          try {
                            await exportResultPdf(data, locale);
                          } catch (_) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(t('error.pdfFailed'))),
                            );
                          }
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: tokens.surfaceChip,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: FaIcon(
                              FontAwesomeIcons.filePdf,
                              size: 14,
                              color: tokens.textMuted3,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(height: 1, color: tokens.borderLight),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ScoreCard(
                          t: t,
                          tokens: tokens,
                          data: data,
                          locale: locale,
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            const FaIcon(
                              FontAwesomeIcons.chartSimple,
                              size: 12,
                              color: AppBrandColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              t('result.performanceMetrics'),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: tokens.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        for (var i = 0; i < data.metrics.length; i++) ...[
                          _MetricRow(
                            tokens: tokens,
                            locale: locale,
                            metric: data.metrics[i],
                            index: i,
                          ),
                          if (i != data.metrics.length - 1)
                            const SizedBox(height: 10),
                        ],
                        const SizedBox(height: 24),
                        _SuggestionCard(t: t, tokens: tokens, data: data),
                        const SizedBox(height: 10),
                        Text(
                          t('result.disclaimer'),
                          style: TextStyle(
                            fontSize: 10,
                            color: tokens.textMuted,
                            height: 1.5,
                          ),
                        ),
                        if (data.improvementVideos.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          RecommendedVideosSection(
                            recommendations: data.improvementVideos,
                            locale: locale,
                            sectionTitle: t('result.recommendedVideos'),
                            viewAllLabel: t('common.viewAll'),
                          ),
                        ],
                        const SizedBox(height: 24),
                        _AnalysisVideo(t: t, tokens: tokens, data: data),
                        const SizedBox(height: 16),
                        _TipBanner(t: t, tokens: tokens),
                      ],
                    ),
                  ),
                ),
                Container(height: 1, color: tokens.borderLight),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: _DoneButton(t: t, data: data),
                ),
              ],
            ),
          ),
          if (openMetricIndex != null) const MetricDetailSheet(),
        ],
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.t,
    required this.tokens,
    required this.data,
    required this.locale,
  });

  final String Function(String) t;
  final AppColorTokens tokens;
  final ResultData data;
  final AppLocale locale;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tokens.primary50, tokens.surface],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.primary100),
      ),
      child: Column(
        children: [
          Text(
            t(
              data.session.displayScore == null
                  ? 'result.algorithmOutput'
                  : 'result.runningScore',
            ).toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.textMuted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          if (data.session.displayScore case final int score)
            ScoreRing(
              size: 128,
              score: score,
              ringColor: data.tier.ring,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$score',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: tokens.ink,
                    ),
                  ),
                  Text(
                    t('result.outOf100'),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  const FaIcon(
                    FontAwesomeIcons.rulerCombined,
                    size: 32,
                    color: AppBrandColors.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t(
                      data.session.formScore == null
                          ? 'result.measurementOnly'
                          : 'result.scoreUnavailable',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: tokens.textMuted3,
                    ),
                  ),
                ],
              ),
            ),
          if (data.session.shouldDisplayScoreCoverage) ...[
            const SizedBox(height: 8),
            Text(
              '${t('result.scoreCoverage')}: ${data.session.formScore!.scoreCoverage}%',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: tokens.textMuted,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: data.tier.badgeBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              data.tier.label(locale),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: data.tier.badgeText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends ConsumerWidget {
  const _MetricRow({
    required this.tokens,
    required this.locale,
    required this.metric,
    required this.index,
  });

  final AppColorTokens tokens;
  final AppLocale locale;
  final MetricResult metric;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final def = metric.def;
    final (statusBg, statusText, illusGradient) = switch (metric.status) {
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
    final displayValue = metric.displayValue(
      insufficientLabel: I18nStrings.t(locale, 'status.insufficientData'),
    );

    return GestureDetector(
      onTap: () =>
          ref.read(resultOpenMetricIndexProvider.notifier).state = index,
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
                    metric.title(locale),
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
                def.stacked && metric.detail == null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            metric.value == null
                                ? I18nStrings.t(
                                    locale,
                                    'status.insufficientData',
                                  )
                                : formatMetricValue(metric.value!, def),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: tokens.ink,
                              height: 1,
                            ),
                          ),
                          Text(
                            def.unit,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        displayValue,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: tokens.ink,
                        ),
                      ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    I18nStrings.t(
                      locale,
                      metricStatusLabelKeyForDef(metric.status, def),
                    ),
                    style: TextStyle(
                      fontSize: 10,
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

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.t,
    required this.tokens,
    required this.data,
  });

  final String Function(String) t;
  final AppColorTokens tokens;
  final ResultData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.amberTintBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.amberTintBorder),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const FaIcon(
                    FontAwesomeIcons.diamond,
                    size: 12,
                    color: Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    t(data.suggestionTitleKey),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: tokens.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 56),
                child: Text(
                  data.suggestion,
                  style: TextStyle(
                    fontSize: 12,
                    color: tokens.textMuted3,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tokens.surface,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: const Center(
                child: FaIcon(
                  FontAwesomeIcons.robot,
                  size: 18,
                  color: AppBrandColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalysisVideo extends StatelessWidget {
  const _AnalysisVideo({
    required this.t,
    required this.tokens,
    required this.data,
  });

  final String Function(String) t;
  final AppColorTokens tokens;
  final ResultData data;

  @override
  Widget build(BuildContext context) {
    // Fresh analyses show the backend visualization. Historical/demo sessions
    // without a visualization URL retain a non-interactive placeholder.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const FaIcon(
              FontAwesomeIcons.video,
              size: 14,
              color: AppBrandColors.primary,
            ),
            const SizedBox(width: 8),
            Text(
              t('result.analysisVideoTitle'),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: tokens.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AnalysisVideoPanel(
          metadata: data.analysisVideo,
          direction: data.direction,
          loadingLabel: t('result.analysisVideoLoading'),
          unavailableLabel: t('result.analysisVideoUnavailable'),
          playbackFailedLabel: t('result.analysisVideoPlaybackFailed'),
          retryLabel: t('result.analysisVideoRetry'),
          unknownLabel: t('result.analysisVideoStatusUnknown'),
          expiredLabel: t('result.analysisVideoExpired'),
          expiresAtLabel: t('result.analysisVideoExpiresAt'),
        ),
      ],
    );
  }
}

class _TipBanner extends StatelessWidget {
  const _TipBanner({required this.t, required this.tokens});

  final String Function(String) t;
  final AppColorTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.primary50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.primary100),
      ),
      child: Row(
        children: [
          const FaIcon(
            FontAwesomeIcons.circleInfo,
            size: 14,
            color: AppBrandColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              t('result.tipBanner'),
              style: TextStyle(
                fontSize: 12,
                color: tokens.textMuted3,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const FaIcon(
            FontAwesomeIcons.arrowTrendUp,
            size: 14,
            color: AppBrandColors.primary,
          ),
        ],
      ),
    );
  }
}

class _DoneButton extends ConsumerWidget {
  const _DoneButton({required this.t, required this.data});

  final String Function(String) t;
  final ResultData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = data.isHistorical ? t('common.back') : t('common.done');
    final icon = data.isHistorical
        ? FontAwesomeIcons.arrowLeft
        : FontAwesomeIcons.check;

    return GestureDetector(
      onTap: () {
        if (data.isHistorical) {
          ref.read(currentScreenProvider.notifier).state = data.returnScreen;
        } else {
          // the interface: `finishResultAndGoHome()`.
          ref.read(sessionHistoryProvider.notifier).addSession(data.session);
          ref.read(currentScreenProvider.notifier).state = AppScreen.home;
        }
      },
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          gradient: AppBrandColors.gradientHeader,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            FaIcon(icon, size: 12, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
