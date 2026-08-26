import 'package:flutter_riverpod/flutter_riverpod.dart';

enum DirectionFilter { all, side, posterior }

enum RangeFilter { all, last30, last90 }

/// the interface: `var directionFilter = 'all'` / `var rangeFilter = 'all'`
/// (script section, ~line 2400).
final historyDirectionFilterProvider = StateProvider<DirectionFilter>((ref) => DirectionFilter.all);
final historyRangeFilterProvider = StateProvider<RangeFilter>((ref) => RangeFilter.all);
