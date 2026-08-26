import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/nav_option.dart';

/// Corresponds to the interface's `var navMiddleSlots = ['trends', 'record', 'help']`
/// — the 3 user-customizable bottom-nav slots between Home and Settings.
/// Changing this (Settings → Quick Action Buttons, Phase 5) re-renders every
/// screen's bottom nav, same as the interface's `renderNavMiddleSlots()` did for
/// every `.app-bottom-nav` on the page.
final navMiddleSlotsProvider = StateProvider<List<NavOptionKey>>(
  (ref) => defaultNavMiddleSlots,
);
