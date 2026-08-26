import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../core/theme/colors.dart';

enum MetricTipTone { good, attention, priority, insufficient }

/// The assessment tip block shared by Result and Trends metric detail sheets.
/// Result keeps the legacy good/attention presentation, while trend summaries
/// may provide a distinct backend-assessment tone and title.
class MetricTipCard extends StatelessWidget {
  const MetricTipCard({
    required this.tokens,
    required this.isGood,
    required this.tipText,
    this.tone,
    this.titleText,
    super.key,
  });

  final AppColorTokens tokens;
  final bool isGood;
  final String tipText;
  final MetricTipTone? tone;
  final String? titleText;

  @override
  Widget build(BuildContext context) {
    final resolvedTone =
        tone ?? (isGood ? MetricTipTone.good : MetricTipTone.attention);
    final backgroundColor = tone == null
        ? isGood
              ? const Color(0xFFECFDF5)
              : tokens.primary50
        : switch (resolvedTone) {
            MetricTipTone.good => const Color(0xFFECFDF5),
            MetricTipTone.attention => tokens.amberTintBg,
            MetricTipTone.priority => AppStatusColors.statusHighBg,
            MetricTipTone.insufficient => tokens.surfaceChip,
          };
    final borderColor = tone == null
        ? isGood
              ? const Color(0xFFA7F3D0)
              : tokens.primary100
        : switch (resolvedTone) {
            MetricTipTone.good => const Color(0xFFA7F3D0),
            MetricTipTone.attention => tokens.amberTintBorder,
            MetricTipTone.priority => const Color(0xFFFED7AA),
            MetricTipTone.insufficient => tokens.borderC,
          };
    final accentColor = tone == null
        ? isGood
              ? const Color(0xFF047857)
              : AppBrandColors.primary
        : switch (resolvedTone) {
            MetricTipTone.good => const Color(0xFF047857),
            MetricTipTone.attention => AppStatusColors.tierFairText,
            MetricTipTone.priority => AppStatusColors.statusHighText,
            MetricTipTone.insufficient => tokens.textMuted2,
          };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FaIcon(
                resolvedTone == MetricTipTone.good
                    ? FontAwesomeIcons.circleCheck
                    : resolvedTone == MetricTipTone.insufficient
                    ? FontAwesomeIcons.circleInfo
                    : FontAwesomeIcons.dumbbell,
                size: 12,
                color: accentColor,
              ),
              const SizedBox(width: 6),
              Text(
                titleText ?? (isGood ? 'Nice work' : 'How to improve'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: tone == null && !isGood ? tokens.ink : accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tipText,
            style: TextStyle(
              fontSize: 12,
              color: tokens.textMuted3,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// The "Your Value" / "Normal Range" stat box, also shared between Result's
/// and Trends' metric detail sheets.
class MetricStatBox extends StatelessWidget {
  const MetricStatBox({
    required this.tokens,
    required this.label,
    required this.value,
    this.valueFontSize = 18,
    this.valueFontWeight = FontWeight.w800,
    this.valueTextAlign = TextAlign.center,
    this.horizontalPadding = 0,
    super.key,
  });

  final AppColorTokens tokens;
  final String label;
  final String value;
  final double valueFontSize;
  final FontWeight valueFontWeight;
  final TextAlign valueTextAlign;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: 12,
        horizontal: horizontalPadding,
      ),
      decoration: BoxDecoration(
        color: tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: tokens.textMuted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            textAlign: valueTextAlign,
            style: TextStyle(
              fontSize: valueFontSize,
              fontWeight: valueFontWeight,
              color: tokens.ink,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
