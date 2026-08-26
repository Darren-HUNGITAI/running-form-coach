import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/nav_option.dart';
import '../../shared/navigation/nav_customization_provider.dart';

/// the interface: two generic `.toggle-switch` buttons (Auto-Detect Angle,
/// Analysis Complete notification) — purely local UI state in the original
/// too, not wired to any real behavior.
final analysisCompleteNotifProvider = StateProvider<bool>((ref) => true);

/// Default Camera Angle bottom sheet open/closed. the interface: `openAngleSheet`/`closeAngleSheet`.
final angleSheetOpenProvider = StateProvider<bool>((ref) => false);

/// Nav customize bottom sheet: open state + the in-progress selection
/// (the interface: `navSheetSelection`, a scratch copy edited in the sheet and
/// only committed to `navMiddleSlots` on Save).
final navCustomizeSheetOpenProvider = StateProvider<bool>((ref) => false);
final navCustomizeSelectionProvider = StateProvider<List<NavOptionKey>>(
  (ref) => [],
);

class SettingsActions {
  SettingsActions(this.ref);
  final Ref ref;

  void openNavCustomizeSheet() {
    ref.read(navCustomizeSelectionProvider.notifier).state = List.of(
      ref.read(navMiddleSlotsProvider),
    );
    ref.read(navCustomizeSheetOpenProvider.notifier).state = true;
  }

  void toggleNavCustomizeOption(NavOptionKey key) {
    final current = ref.read(navCustomizeSelectionProvider);
    if (current.contains(key)) {
      ref.read(navCustomizeSelectionProvider.notifier).state = current
          .where((k) => k != key)
          .toList();
    } else {
      if (current.length >= 3) return;
      ref.read(navCustomizeSelectionProvider.notifier).state = [
        ...current,
        key,
      ];
    }
  }

  void moveNavCustomizeOption(int index, int direction) {
    final current = List.of(ref.read(navCustomizeSelectionProvider));
    final target = index + direction;
    if (target < 0 || target >= current.length) return;
    final item = current.removeAt(index);
    current.insert(target, item);
    ref.read(navCustomizeSelectionProvider.notifier).state = current;
  }

  void saveNavCustomization() {
    ref.read(navMiddleSlotsProvider.notifier).state = List.of(
      ref.read(navCustomizeSelectionProvider),
    );
    ref.read(navCustomizeSheetOpenProvider.notifier).state = false;
  }
}

final settingsActionsProvider = Provider<SettingsActions>(
  (ref) => SettingsActions(ref),
);
