import '../../shared/navigation/app_shell.dart';

/// Implements the interface's `QUICK_ACTION_NAV_DEFS` / `navMiddleSlots`
/// (script section, ~line 2621) — the 3 customizable bottom-nav middle
/// slots, between the fixed Home and Settings buttons.
enum NavOptionKey { record, upload, trends, history, help }

class NavOptionDef {
  const NavOptionDef({
    required this.icon,
    required this.labelKey,
    required this.target,
    this.special = false,
  });

  /// FontAwesome icon name from the interface (e.g. `fa-video`), kept as a string
  /// key so it's easy to diff against the original rather than committing
  /// to a specific font_awesome_flutter constant name here.
  final String icon;
  final String labelKey;
  final AppScreen target;

  /// `record` renders as the raised gradient FAB, not a plain nav item.
  final bool special;
}

const Map<NavOptionKey, NavOptionDef> quickActionNavDefs = {
  NavOptionKey.record: NavOptionDef(
    icon: 'fa-video',
    labelKey: 'home.startRecording',
    target: AppScreen.record,
    special: true,
  ),
  NavOptionKey.upload: NavOptionDef(
    icon: 'fa-cloud-upload-alt',
    labelKey: 'nav.upload',
    target: AppScreen.upload,
  ),
  NavOptionKey.trends: NavOptionDef(
    icon: 'fa-chart-line',
    labelKey: 'nav.trends',
    target: AppScreen.trends,
  ),
  NavOptionKey.history: NavOptionDef(
    icon: 'fa-clock-rotate-left',
    labelKey: 'nav.history',
    target: AppScreen.history,
  ),
  NavOptionKey.help: NavOptionDef(
    icon: 'fa-robot',
    labelKey: 'nav.help',
    target: AppScreen.help,
  ),
};

/// Default from the interface: `var navMiddleSlots = ['trends', 'record', 'help']`.
const List<NavOptionKey> defaultNavMiddleSlots = [NavOptionKey.trends, NavOptionKey.record, NavOptionKey.help];
