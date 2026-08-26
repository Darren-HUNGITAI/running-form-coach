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
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/retry_error_banner.dart';
import 'history_controller.dart';

/// Implements the interface's `#screen-history` (lines ~1186-1231).
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final allSessions = ref.watch(sessionHistoryProvider);
    final syncState = ref.watch(historySyncProvider);
    final directionFilter = ref.watch(historyDirectionFilterProvider);
    final rangeFilter = ref.watch(historyRangeFilterProvider);

    final maxDays = switch (rangeFilter) {
      RangeFilter.last30 => 30,
      RangeFilter.last90 => 90,
      RangeFilter.all => null,
    };
    final filtered = allSessions.where((s) {
      final passDir = switch (directionFilter) {
        DirectionFilter.all => true,
        DirectionFilter.side => s.viewType.startsWith('side_'),
        DirectionFilter.posterior => s.viewType == 'rear',
      };
      return passDir && (maxDays == null || s.daysAgo <= maxDays);
    }).toList();

    return Scaffold(
      backgroundColor: tokens.surfaceAlt,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              color: tokens.surface,
              child: Text(
                t('nav.history'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: tokens.ink,
                ),
              ),
            ),
          ),
          Container(height: 1, color: tokens.borderLight),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('history.allSessions').toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.textMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _Chip(
                          label: t('common.all'),
                          active: directionFilter == DirectionFilter.all,
                          onTap: () =>
                              ref
                                  .read(historyDirectionFilterProvider.notifier)
                                  .state = DirectionFilter
                                  .all,
                        ),
                        const SizedBox(width: 8),
                        _Chip(
                          label: t('history.sideView'),
                          active: directionFilter == DirectionFilter.side,
                          onTap: () =>
                              ref
                                  .read(historyDirectionFilterProvider.notifier)
                                  .state = DirectionFilter
                                  .side,
                        ),
                        const SizedBox(width: 8),
                        _Chip(
                          label: t('history.posteriorView'),
                          active: directionFilter == DirectionFilter.posterior,
                          onTap: () =>
                              ref
                                  .read(historyDirectionFilterProvider.notifier)
                                  .state = DirectionFilter
                                  .posterior,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _Chip(
                          label: t('history.allTime'),
                          active: rangeFilter == RangeFilter.all,
                          onTap: () =>
                              ref
                                      .read(historyRangeFilterProvider.notifier)
                                      .state =
                                  RangeFilter.all,
                        ),
                        const SizedBox(width: 8),
                        _Chip(
                          label: t('history.last30'),
                          active: rangeFilter == RangeFilter.last30,
                          onTap: () =>
                              ref
                                      .read(historyRangeFilterProvider.notifier)
                                      .state =
                                  RangeFilter.last30,
                        ),
                        const SizedBox(width: 8),
                        _Chip(
                          label: t('history.last90'),
                          active: rangeFilter == RangeFilter.last90,
                          onTap: () =>
                              ref
                                      .read(historyRangeFilterProvider.notifier)
                                      .state =
                                  RangeFilter.last90,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (syncState.hasError) ...[
                    RetryErrorBanner(
                      tokens: tokens,
                      message: t('history.syncError'),
                      retryLabel: t('common.retry'),
                      onRetry: () => ref.invalidate(historySyncProvider),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (syncState.isLoading && allSessions.isEmpty)
                    const Center(child: CircularProgressIndicator())
                  else if (filtered.isEmpty)
                    Center(
                      child: Text(
                        t('history.noMatch'),
                        style: TextStyle(fontSize: 12, color: tokens.textMuted),
                      ),
                    )
                  else
                    for (final s in filtered) ...[
                      _SessionTile(tokens: tokens, session: s),
                      if (s != filtered.last) const SizedBox(height: 8),
                    ],
                ],
              ),
            ),
          ),
          const AppBottomNav(),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppBrandColors.primary : tokens.surfaceChip,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : tokens.textMuted3,
          ),
        ),
      ),
    );
  }
}

class _SessionTile extends ConsumerWidget {
  const _SessionTile({required this.tokens, required this.session});

  final AppColorTokens tokens;
  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tier = getSessionScoreTier(session);
    final locale = ref.watch(localeProvider);
    return GestureDetector(
      // the interface: `viewSessionResult(sessionHistory[idx], 'screen-history')`.
      onTap: () {
        ref.read(resultParamsProvider.notifier).state = ResultParams(
          viewType: session.viewType,
          sessionOverride: session,
          isHistorical: true,
          returnScreen: AppScreen.history,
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
