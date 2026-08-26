import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mappers/session_api_mapper.dart';
import '../models/session.dart';
import '../services/api_client.dart';

/// Implements the interface's `var sessionHistory = [...]` (script section,
/// ~line 1634). This is throwaway demo data — will be replaced by real API
/// calls to the Python backend later; kept isolated here so that swap is a
/// single-file change. Seed values only; the live, mutable list is
/// [sessionHistoryProvider] (the interface mutates this array directly, e.g.
/// `finishResultAndGoHome`'s `unshift`, and every screen re-reads the same
/// global — the provider is the Riverpod equivalent of that shared mutable
/// array).
// Retained only as legacy design-reference data; live state starts empty.
// ignore: unused_element
const List<Session> _seedSessionHistory = [
  Session(
    viewType: 'side_right',
    date: 'Jul 17, 2026',
    time: '6:45 AM',
    daysAgo: 0,
    score: 78,
    metrics: {
      'kneeFlexion': 33,
      'trunkLean': 11,
      'cadence': 162,
      'overstride': 0.12,
      'verticalOsc': 0.088,
    },
  ),
  Session(
    viewType: 'side_right',
    date: 'Jul 11, 2026',
    time: '6:32 AM',
    daysAgo: 6,
    score: 82,
    metrics: {
      'kneeFlexion': 42,
      'trunkLean': 12,
      'cadence': 168,
      'overstride': 0.08,
      'verticalOsc': 0.092,
    },
  ),
  Session(
    viewType: 'rear',
    date: 'Jul 4, 2026',
    time: '7:10 AM',
    daysAgo: 13,
    score: 76,
    metrics: {'pelvicTilt': 2.0, 'trunkRotation': 0.06},
  ),
  Session(
    viewType: 'side_right',
    date: 'Jun 27, 2026',
    time: '6:50 AM',
    daysAgo: 20,
    score: 74,
    metrics: {
      'kneeFlexion': 39,
      'trunkLean': 13,
      'cadence': 165,
      'overstride': 0.09,
      'verticalOsc': 0.096,
    },
  ),
  Session(
    viewType: 'rear',
    date: 'Jun 20, 2026',
    time: '7:05 AM',
    daysAgo: 27,
    score: 70,
    metrics: {'pelvicTilt': 3.5, 'trunkRotation': 0.10},
  ),
  Session(
    viewType: 'side_left',
    date: 'Jun 13, 2026',
    time: '6:40 AM',
    daysAgo: 34,
    score: 67,
    metrics: {
      'kneeFlexion': 36,
      'trunkLean': 15,
      'cadence': 161,
      'overstride': 0.11,
      'verticalOsc': 0.10,
    },
  ),
  Session(
    viewType: 'side_right',
    date: 'Jun 6, 2026',
    time: '7:15 AM',
    daysAgo: 41,
    score: 64,
    metrics: {
      'kneeFlexion': 33,
      'trunkLean': 17,
      'cadence': 157,
      'overstride': 0.13,
      'verticalOsc': 0.106,
    },
  ),
  Session(
    viewType: 'rear',
    date: 'May 30, 2026',
    time: '6:55 AM',
    daysAgo: 48,
    score: 61,
    metrics: {'pelvicTilt': 4.2, 'trunkRotation': 0.16},
  ),
  Session(
    viewType: 'side_right',
    date: 'May 23, 2026',
    time: '7:00 AM',
    daysAgo: 55,
    score: 58,
    metrics: {
      'kneeFlexion': 30,
      'trunkLean': 19,
      'cadence': 152,
      'overstride': 0.16,
      'verticalOsc': 0.115,
    },
  ),
];

/// IndexedStack 會預先建立結果頁；空歷史時使用這個不可見的 0 分預設值，
/// 不會寫入首頁、歷史或趨勢資料。
const _emptySession = Session(
  viewType: 'side_right',
  date: '',
  time: '',
  daysAgo: 0,
  score: null,
  metrics: {},
);

/// Find the latest session for the same stable capture-view family.
Session findLatestSessionFor(List<Session> sessions, String? viewType) {
  final isPosterior = viewType == 'rear';
  for (final s in sessions) {
    if (s.isPosterior == isPosterior) return s;
  }
  return sessions.isEmpty ? _emptySession : sessions.first;
}

class SessionHistoryNotifier extends StateNotifier<List<Session>> {
  /// 首次使用不載入任何範例紀錄；資料僅在真實分析完成後寫入。
  SessionHistoryNotifier({
    required Future<List<HistoryApiItem>> Function() fetchHistory,
    DateTime Function()? now,
  }) : _fetchHistory = fetchHistory,
       _now = now ?? DateTime.now,
       super(const []);

  final Future<List<HistoryApiItem>> Function() _fetchHistory;
  final DateTime Function() _now;
  Future<void>? _activeSync;

  Future<void> sync() {
    return _activeSync ??= _syncOnce().whenComplete(() => _activeSync = null);
  }

  Future<void> _syncOnce() async {
    final items = await _fetchHistory();
    final byId = <int, Session>{};
    for (final session in state) {
      final id = session.historyId;
      if (id != null) byId[id] = session;
    }
    final withoutId = state
        .where((session) => session.historyId == null)
        .toList(growable: false);
    for (final item in items) {
      final createdAt = item.createdAt;
      if (item.id <= 0 || createdAt == null) continue;
      byId[item.id] = sessionFromHistoryFields(
        historyId: item.id,
        viewType: item.viewType,
        metrics: item.metrics,
        createdAt: createdAt,
        currentTime: _now(),
        analysisVideo: item.analysisVideo,
        reportZh: item.reportZh,
        reportEn: item.reportEn,
        reportSource: item.reportSource,
        reportFallbackReason: item.reportFallbackReason,
      );
    }
    final merged = [...byId.values, ...withoutId]
      ..sort((a, b) {
        final left = a.recordedAt;
        final right = b.recordedAt;
        if (left == null && right == null) return 0;
        if (left == null) return 1;
        if (right == null) return -1;
        return right.compareTo(left);
      });
    state = merged;
  }

  /// 真實 API 分析完成後，直接插入後端回傳的當次結果。
  void addSession(Session session) {
    state = [
      session,
      for (final existing in state)
        if (session.historyId == null ||
            existing.historyId != session.historyId)
          existing,
    ];
  }
}

final sessionHistoryProvider =
    StateNotifierProvider<SessionHistoryNotifier, List<Session>>(
      (ref) => SessionHistoryNotifier(
        fetchHistory: ref.read(apiClientProvider).fetchHistory,
      ),
    );

final historySyncProvider = FutureProvider<void>((ref) {
  return ref.read(sessionHistoryProvider.notifier).sync();
});
