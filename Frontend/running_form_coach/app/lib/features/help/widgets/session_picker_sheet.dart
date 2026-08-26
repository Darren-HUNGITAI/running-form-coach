import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/i18n/i18n_strings.dart';
import '../../../core/i18n/locale_provider.dart';
import '../../../core/theme/theme.dart';
import '../../../data/mock/sessions_mock.dart';
import '../../../data/models/score_tier.dart';
import '../help_controller.dart';

/// Implements the interface's `#session-picker-sheet` (lines ~1401-1412) — pick a
/// past session to ask the AI assistant about.
class SessionPickerSheet extends ConsumerWidget {
  const SessionPickerSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    final sessions = ref.watch(sessionHistoryProvider);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () =>
                ref.read(sessionPickerOpenProvider.notifier).state = false,
            child: Container(color: Colors.black.withValues(alpha: 0.4)),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.7,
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
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        I18nStrings.t(locale, 'help.askAboutSession'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: tokens.ink,
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            ref.read(sessionPickerOpenProvider.notifier).state =
                                false,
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
                      children: [
                        for (final s in sessions) ...[
                          GestureDetector(
                            onTap: () {
                              ref
                                      .read(sessionPickerOpenProvider.notifier)
                                      .state =
                                  false;
                              ref
                                  .read(chatControllerProvider.notifier)
                                  .askAboutSession(s);
                            },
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
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: getSessionScoreTier(s).badgeBg,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Center(
                                      child: Text(
                                        s.displayScore?.toString() ?? '—',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: getSessionScoreTier(
                                            s,
                                          ).badgeText,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.directionLabel(locale),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: tokens.ink,
                                          ),
                                        ),
                                        Text(
                                          '${s.date} · ${s.time}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: tokens.textMuted,
                                          ),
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
                          ),
                          if (s != sessions.last) const SizedBox(height: 8),
                        ],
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
