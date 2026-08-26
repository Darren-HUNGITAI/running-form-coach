import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/theme.dart';
import '../../data/mock/sessions_mock.dart';
import '../../data/models/score_tier.dart';
import '../../data/models/session.dart';
import '../../shared/navigation/app_shell.dart';
import '../../shared/navigation/result_params_provider.dart';
import '../../shared/settings/user_profile_provider.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/avatar_image.dart';
import '../../shared/widgets/fa_icon_map.dart';
import '../../shared/widgets/score_ring.dart';

/// Home dashboard for the running-form coaching workflow.
/// phone status bar row (`9:41` / signal / wifi / battery) — that only
/// existed so the desktop demo looked like a phone inside a browser tab; a
/// real device already renders its own OS status bar there. See project
/// plan for this and the dropped `#phone-frame` bezel.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);

    final sessionHistory = ref.watch(sessionHistoryProvider);
    final latest = sessionHistory.isEmpty ? null : sessionHistory.first;
    final tier = getSessionScoreTier(latest);
    final isPosterior = latest?.isPosterior ?? false;

    return Scaffold(
      backgroundColor: tokens.surfaceAlt,
      body: Column(
        children: [
          _Header(t: t),
          Expanded(
            child: Transform.translate(
              // the interface: `-mt-4` pulls the scroll body up under the header's
              // rounded bottom corners.
              offset: const Offset(0, -16),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ScoreCard(
                      t: t,
                      tokens: tokens,
                      locale: locale,
                      tier: tier,
                      isPosterior: isPosterior,
                      latest: latest,
                    ),
                    const SizedBox(height: 20),
                    _QuickActionsLabel(t: t, tokens: tokens),
                    const SizedBox(height: 12),
                    _StartRecordingButton(t: t, ref: ref),
                    const SizedBox(height: 12),
                    _QuickActionsGrid(t: t, tokens: tokens, ref: ref),
                    if (sessionHistory.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _RecentSessionsHeader(t: t, tokens: tokens, ref: ref),
                      const SizedBox(height: 12),
                      _RecentSessionsList(
                        tokens: tokens,
                        sessionHistory: sessionHistory,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const AppBottomNav(),
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.t});

  final String Function(String) t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    return Container(
      decoration: const BoxDecoration(
        gradient: AppBrandColors.gradientHeader,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      // Keep the gradient edge-to-edge while placing interactive header
      // content below notches and the system status bar.
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                    onTap: () =>
                        ref.read(currentScreenProvider.notifier).state =
                            AppScreen.settings,
                    child: Container(
                      key: const Key('home-header-settings-button'),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(
                        child: AvatarImage(
                          path: profile.avatarPath,
                          iconSize: 14,
                        ),
                      ),
                    ),
                  ),
              ),
              const SizedBox(height: 16),
              // Product identity
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: const [
                  Text(
                    'Running Form Coach',
                    style: TextStyle(
                      fontSize: 26,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  SizedBox(width: 8),
                  Opacity(
                    opacity: 0.9,
                    child: FaIcon(
                      FontAwesomeIcons.personRunning,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Opacity(
                opacity: 0.75,
                child: Text(
                  t('home.tagline'),
                  style: const TextStyle(fontSize: 11, color: Colors.white),
                ),
              ),
              const SizedBox(height: 20),
              Opacity(
                opacity: 0.8,
                child: Text(
                  t('home.welcomeBack'),
                  style: const TextStyle(fontSize: 12, color: Colors.white),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${t('home.greetingPrefix')} ',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    '${profile.firstName} 👋',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.t,
    required this.tokens,
    required this.locale,
    required this.tier,
    required this.isPosterior,
    required this.latest,
  });

  final String Function(String) t;
  final AppColorTokens tokens;
  final AppLocale locale;
  final ScoreTier tier;
  final bool isPosterior;
  final Session? latest;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t(
              latest?.displayScore == null
                  ? 'result.algorithmOutput'
                  : 'home.lastScore',
            ).toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.textMuted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: switch (latest?.displayScore) {
              final int score => ScoreRing(
                size: 144,
                score: score,
                ringColor: tier.ring,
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
                      tier.label(locale),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tier.textColor,
                      ),
                    ),
                  ],
                ),
              ),
              null => Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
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
                        latest?.formScore == null
                            ? 'result.measurementOnly'
                            : 'result.scoreUnavailable',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: tokens.textMuted3),
                    ),
                  ],
                ),
              ),
            },
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: tokens.primary50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.primary100),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FaIcon(
                  FontAwesomeIcons.personRunning,
                  size: 18,
                  color: AppBrandColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: latest == null
                      ? Text(
                          t('home.noAnalysisSummary'),
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted3,
                            height: 1.4,
                          ),
                        )
                      : isPosterior
                      ? Text(
                          t('home.posteriorSummary'),
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted3,
                            height: 1.4,
                          ),
                        )
                      : Text(
                          t('home.sideSummary'),
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted3,
                            height: 1.4,
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: latest == null
                ? const SizedBox.shrink()
                : Text(
                    '${t('home.lastAnalyzed')}${latest!.date}',
                    style: TextStyle(fontSize: 10, color: tokens.textMuted),
                  ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsLabel extends StatelessWidget {
  const _QuickActionsLabel({required this.t, required this.tokens});

  final String Function(String) t;
  final AppColorTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Text(
      t('home.quickActions').toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: tokens.textMuted,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _StartRecordingButton extends StatelessWidget {
  const _StartRecordingButton({required this.t, required this.ref});

  final String Function(String) t;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () =>
          ref.read(currentScreenProvider.notifier).state = AppScreen.record,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          gradient: AppBrandColors.gradientHeader,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const FaIcon(
                FontAwesomeIcons.video,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                t('home.startRecording'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            FaIcon(
              FontAwesomeIcons.arrowRight,
              color: Colors.white.withValues(alpha: 0.7),
              size: 14,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid({
    required this.t,
    required this.tokens,
    required this.ref,
  });

  final String Function(String) t;
  final AppColorTokens tokens;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        icon: 'fa-cloud-upload-alt',
        label: t('home.uploadVideo'),
        colors: const [Color(0xFF4F46E5), Color(0xFF7C3AED)],
        target: AppScreen.upload,
      ),
      (
        icon: 'fa-chart-line',
        label: t('nav.trends'),
        colors: const [Color(0xFF2563EB), Color(0xFF0EA5E9)],
        target: AppScreen.trends,
      ),
      (
        icon: 'fa-clock-rotate-left',
        label: t('nav.history'),
        colors: const [Color(0xFF0F766E), Color(0xFF14B8A6)],
        target: AppScreen.history,
      ),
      (
        icon: 'fa-robot',
        label: t('home.helpCenter'),
        colors: const [Color(0xFF7C3AED), Color(0xFFDB2777)],
        target: AppScreen.help,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.4,
      children: [
        for (final item in items)
          GestureDetector(
            onTap: () =>
                ref.read(currentScreenProvider.notifier).state = item.target,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: item.colors,
                  ),
                  border: Border.all(color: tokens.borderC),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: FaIcon(
                          faIconMap[item.icon],
                          size: 18,
                          color: AppBrandColors.primary,
                        ),
                      ),
                      Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RecentSessionsHeader extends StatelessWidget {
  const _RecentSessionsHeader({
    required this.t,
    required this.tokens,
    required this.ref,
  });

  final String Function(String) t;
  final AppColorTokens tokens;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          t('home.recentSessions').toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: tokens.textMuted,
            letterSpacing: 0.5,
          ),
        ),
        GestureDetector(
          onTap: () => ref.read(currentScreenProvider.notifier).state =
              AppScreen.history,
          child: Text(
            t('home.seeAll'),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppBrandColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentSessionsList extends StatelessWidget {
  const _RecentSessionsList({
    required this.tokens,
    required this.sessionHistory,
  });

  final AppColorTokens tokens;
  final List<Session> sessionHistory;

  @override
  Widget build(BuildContext context) {
    final recent = sessionHistory.take(3).toList();
    if (recent.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final s in recent) ...[
          _RecentSessionTile(tokens: tokens, session: s),
          if (s != recent.last) const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _RecentSessionTile extends ConsumerWidget {
  const _RecentSessionTile({required this.tokens, required this.session});

  final AppColorTokens tokens;
  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tier = getSessionScoreTier(session);
    final locale = ref.watch(localeProvider);
    return GestureDetector(
      // the interface: `viewSessionResult(sessionHistory[i], 'screen-home')`.
      onTap: () {
        ref.read(resultParamsProvider.notifier).state = ResultParams(
          viewType: session.viewType,
          sessionOverride: session,
          isHistorical: true,
          returnScreen: AppScreen.home,
        );
        ref.read(currentScreenProvider.notifier).state = AppScreen.result;
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.borderC),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tier.badgeBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  session.displayScore?.toString() ?? '—',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: tier.badgeText,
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
                    session.directionLabel(locale),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                  Text(
                    '${session.date} · ${session.time}',
                    style: TextStyle(fontSize: 11, color: tokens.textMuted),
                  ),
                ],
              ),
            ),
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
