import 'package:flutter/material.dart';

import '../../../core/i18n/i18n_strings.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/theme.dart';
import '../improvement_videos.dart';

class RecommendedVideosSection extends StatelessWidget {
  const RecommendedVideosSection({
    required this.recommendations,
    required this.locale,
    required this.sectionTitle,
    required this.viewAllLabel,
    super.key,
  });

  final List<ImprovementVideoRecommendation> recommendations;
  final AppLocale locale;
  final String sectionTitle;
  final String viewAllLabel;

  @override
  Widget build(BuildContext context) {
    if (recommendations.isEmpty) return const SizedBox.shrink();

    final tokens = AppTokens.of(context);
    final firstMetric = recommendations.first.targetMetrics.first;
    final preview = recommendations
        .where(
          (recommendation) =>
              recommendation.targetMetrics.contains(firstMetric),
        )
        .take(2)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.play_circle_outline,
                  size: 16,
                  color: AppBrandColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  sectionTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: tokens.ink,
                  ),
                ),
              ],
            ),
            InkWell(
              key: const ValueKey('view-all-improvement-videos'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => AllImprovementVideosPage(
                    recommendations: recommendations,
                    locale: locale,
                    title: sectionTitle,
                  ),
                ),
              ),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  children: [
                    Text(
                      viewAllLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppBrandColors.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: AppBrandColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (preview.length == 1)
          Center(
            child: SizedBox(
              width: 250,
              child: _ImprovementVideoCard(
                recommendation: preview.single,
                locale: locale,
                tokens: tokens,
              ),
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < preview.length; index++) ...[
                Expanded(
                  child: _ImprovementVideoCard(
                    recommendation: preview[index],
                    locale: locale,
                    tokens: tokens,
                  ),
                ),
                if (index != preview.length - 1) const SizedBox(width: 12),
              ],
            ],
          ),
      ],
    );
  }
}

class AllImprovementVideosPage extends StatelessWidget {
  const AllImprovementVideosPage({
    required this.recommendations,
    required this.locale,
    required this.title,
    super.key,
  });

  final List<ImprovementVideoRecommendation> recommendations;
  final AppLocale locale;
  final String title;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.surface,
      appBar: AppBar(
        backgroundColor: tokens.surface,
        foregroundColor: tokens.ink,
        elevation: 0,
        title: Text(title),
      ),
      body: SafeArea(
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 20,
            mainAxisExtent: 218,
          ),
          itemCount: recommendations.length,
          itemBuilder: (context, index) => _ImprovementVideoCard(
            recommendation: recommendations[index],
            locale: locale,
            tokens: tokens,
          ),
        ),
      ),
    );
  }
}

class ImprovementGifViewerPage extends StatelessWidget {
  const ImprovementGifViewerPage({
    required this.recommendation,
    required this.locale,
    super.key,
  });

  final ImprovementVideoRecommendation recommendation;
  final AppLocale locale;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('improvement-gif-viewer'),
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                key: const ValueKey('close-improvement-gif-viewer'),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
            Expanded(
              child: Center(
                child: _RemoteImprovementGif(
                  recommendation: recommendation,
                  locale: locale,
                  fit: BoxFit.contain,
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white70,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
              child: Column(
                children: [
                  Text(
                    recommendation.title(locale),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    recommendation.targetLabel(locale),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImprovementVideoCard extends StatelessWidget {
  const _ImprovementVideoCard({
    required this.recommendation,
    required this.locale,
    required this.tokens,
  });

  final ImprovementVideoRecommendation recommendation;
  final AppLocale locale;
  final AppColorTokens tokens;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: ValueKey('improvement-card-${recommendation.id}'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (context) => ImprovementGifViewerPage(
            recommendation: recommendation,
            locale: locale,
          ),
        ),
      ),
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 150,
              width: double.infinity,
              child: _RemoteImprovementGif(
                recommendation: recommendation,
                locale: locale,
                fit: BoxFit.cover,
                backgroundColor: tokens.surfaceChip,
                foregroundColor: AppBrandColors.primary,
                showPlayOverlay: true,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            recommendation.title(locale),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            recommendation.targetLabel(locale),
            style: TextStyle(fontSize: 10, color: tokens.textMuted2),
          ),
        ],
      ),
    );
  }
}

class _RemoteImprovementGif extends StatefulWidget {
  const _RemoteImprovementGif({
    required this.recommendation,
    required this.locale,
    required this.fit,
    required this.backgroundColor,
    required this.foregroundColor,
    this.showPlayOverlay = false,
  });

  final ImprovementVideoRecommendation recommendation;
  final AppLocale locale;
  final BoxFit fit;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool showPlayOverlay;

  @override
  State<_RemoteImprovementGif> createState() => _RemoteImprovementGifState();
}

class _RemoteImprovementGifState extends State<_RemoteImprovementGif> {
  var _loadAttempt = 0;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      widget.recommendation.videoUrl.toString(),
      key: ValueKey(
        'improvement-gif-${widget.recommendation.id}-$_loadAttempt',
      ),
      fit: widget.fit,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (!widget.showPlayOverlay ||
            (!wasSynchronouslyLoaded && frame == null)) {
          return child;
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            child,
            Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Color(0xFF0B2530),
                  size: 22,
                ),
              ),
            ),
          ],
        );
      },
      errorBuilder: (context, error, stackTrace) => Container(
        color: widget.backgroundColor,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.fitness_center, size: 28, color: widget.foregroundColor),
            const SizedBox(height: 4),
            Text(
              I18nStrings.t(widget.locale, 'result.improvementVideoLoadFailed'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: widget.foregroundColor),
            ),
            TextButton(
              key: ValueKey(
                'retry-improvement-gif-${widget.recommendation.id}',
              ),
              onPressed: () => setState(() => _loadAttempt++),
              style: TextButton.styleFrom(
                foregroundColor: widget.foregroundColor,
                minimumSize: const Size(44, 28),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(I18nStrings.t(widget.locale, 'common.retry')),
            ),
          ],
        ),
      ),
    );
  }
}
