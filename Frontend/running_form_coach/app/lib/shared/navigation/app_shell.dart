import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../features/analyzing/analyzing_screen.dart';
import '../../features/help/help_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/record/record_screen.dart';
import '../../features/result/result_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/trends/trends_screen.dart';
import '../../features/trim/trim_screen.dart';
import '../../features/upload/upload_screen.dart';
import '../../data/mock/sessions_mock.dart';
import '../../features/trends/trends_controller.dart';
import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../widgets/coming_soon_screen.dart';

/// One entry per `#screen-xxx` div in the interface, plus `trim` (new — not in
/// the interface, see `features/trim/`). Appended at the end rather than inserted
/// where it logically belongs in the flow, so existing screens keep their
/// `.index` — `IndexedStack` below picks children by index.
enum AppScreen {
  home,
  record,
  upload,
  analyzing,
  result,
  trends,
  history,
  help,
  settings,
  profile,
  terms,
  privacy,
  trim,
}

/// Corresponds to the interface's `showScreen(id)` — a single piece of state
/// selects which screen is visible. No go_router / named routes: this is a
/// deliberate 1:1 match of the original's show/hide model (see navigation model).
final currentScreenProvider = StateProvider<AppScreen>((ref) => AppScreen.home);

/// Renders the currently-selected screen using [IndexedStack] so inactive
/// screens stay mounted (state preserved) instead of being rebuilt from
/// scratch — matching the interface's `display:none` (hidden, not destroyed)
/// behavior rather than Flutter's usual push/pop semantics.
///
/// Order here MUST match [AppScreen]'s declaration order — `IndexedStack`
/// picks children by `.index`.
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentScreenProvider);
    final locale = ref.watch(localeProvider);
    ref.watch(historySyncProvider);
    ref.listen<AppScreen>(currentScreenProvider, (previous, next) {
      if (next == AppScreen.history || next == AppScreen.trends) {
        ref.invalidate(historySyncProvider);
      }
      if (next == AppScreen.trends) {
        final facing = ref.read(trendsSideSubIsLeftProvider) ? 'left' : 'right';
        ref.invalidate(sideViewTrendSummaryProvider(facing));
      }
    });

    return IndexedStack(
      index: current.index,
      children: [
        const HomeScreen(),
        const RecordScreen(),
        const UploadScreen(),
        const AnalyzingScreen(),
        const ResultScreen(),
        const TrendsScreen(),
        const HistoryScreen(),
        const HelpScreen(),
        const SettingsScreen(),
        const ProfileScreen(),
        ComingSoonScreen(
          title: I18nStrings.t(locale, 'settings.terms'),
          icon: FontAwesomeIcons.fileLines,
        ),
        ComingSoonScreen(
          title: I18nStrings.t(locale, 'settings.privacy'),
          icon: FontAwesomeIcons.shieldHalved,
        ),
        const TrimScreen(),
      ],
    );
  }
}
