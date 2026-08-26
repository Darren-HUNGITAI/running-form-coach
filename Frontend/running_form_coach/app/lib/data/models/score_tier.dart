import 'package:flutter/widgets.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/theme/colors.dart';
import 'session.dart';

/// Implements the interface's `getScoreTier(score)` (script section, ~line 2038).
class ScoreTier {
  const ScoreTier({
    required this.labelKey,
    required this.textColor,
    required this.badgeBg,
    required this.badgeText,
    required this.ring,
  });

  final String labelKey;
  final Color textColor;
  final Color badgeBg;
  final Color badgeText;
  final Color ring;

  String label(AppLocale locale) => I18nStrings.t(locale, labelKey);
}

const _good = ScoreTier(
  labelKey: 'tier.good',
  textColor: AppStatusColors.tierGoodText,
  badgeBg: AppStatusColors.tierGoodBadgeBg,
  badgeText: AppStatusColors.tierGoodBadgeText,
  ring: Color(0xFF10B981),
);
const _fair = ScoreTier(
  labelKey: 'tier.fair',
  textColor: AppStatusColors.tierFairText,
  badgeBg: AppStatusColors.tierFairBadgeBg,
  badgeText: AppStatusColors.tierFairBadgeText,
  ring: Color(0xFFD97706),
);
const _needsWork = ScoreTier(
  labelKey: 'tier.needsWork',
  textColor: AppStatusColors.tierPoorText,
  badgeBg: AppStatusColors.tierPoorBadgeBg,
  badgeText: AppStatusColors.tierPoorBadgeText,
  ring: Color(0xFFDC2626),
);

const _notScored = ScoreTier(
  labelKey: 'result.notScored',
  textColor: AppBrandColors.primary600,
  badgeBg: Color(0xFFE0E7FF),
  badgeText: AppBrandColors.primary700,
  ring: AppBrandColors.primary,
);

const _backendFormScore = ScoreTier(
  labelKey: 'tier.formScore',
  textColor: AppBrandColors.primary600,
  badgeBg: Color(0xFFE0E7FF),
  badgeText: AppBrandColors.primary700,
  ring: AppBrandColors.primary,
);

ScoreTier getScoreTier(int? score) {
  if (score == null) return _notScored;
  if (score >= 80) return _good;
  if (score >= 60) return _fair;
  return _needsWork;
}

ScoreTier getSessionScoreTier(Session? session) {
  if (session?.formScore?.isAvailable ?? false) return _backendFormScore;
  if (session?.formScore != null) return _notScored;
  return getScoreTier(session?.displayScore);
}
