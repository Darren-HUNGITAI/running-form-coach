import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../data/models/session.dart';
import '../../data/services/api_client.dart';
import '../../core/i18n/api_error_localizer.dart';

enum HelpTab { guide, chat }

final helpTabProvider = StateProvider<HelpTab>((ref) => HelpTab.guide);
final sessionPickerOpenProvider = StateProvider<bool>((ref) => false);

enum ChatSender { ai, user }

class ChatMessage {
  const ChatMessage({
    required this.from,
    required this.text,
    this.isPending = false,
  });

  final ChatSender from;
  final String text;
  final bool isPending;
}

class ChatController extends StateNotifier<List<ChatMessage>> {
  ChatController(this._ref) : super(const []) {
    reset();
  }

  final Ref _ref;

  /// the interface: `resetChat()`, called every time the Chat tab is opened.
  void reset() {
    final locale = _ref.read(localeProvider);
    state = [
      ChatMessage(
        from: ChatSender.ai,
        text: I18nStrings.t(locale, 'help.chatWelcome'),
      ),
    ];
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;
    final userText = text.trim();
    final locale = _ref.read(localeProvider);
    state = [
      ...state,
      ChatMessage(from: ChatSender.user, text: userText),
      ChatMessage(
        from: ChatSender.ai,
        text: I18nStrings.t(locale, 'help.chatPending'),
        isPending: true,
      ),
    ];
    try {
      final reply = await _ref
          .read(apiClientProvider)
          .chat(
            _apiMessages(),
            language: locale == AppLocale.en ? 'en' : 'zh-TW',
          );
      _replaceLatestPending(reply);
    } on ApiException catch (error) {
      _replaceLatestPending(localizeApiError(locale, error));
    } catch (_) {
      _replaceLatestPending(I18nStrings.t(locale, 'error.chatFailed'));
    }
  }

  Future<void> askAboutSession(Session s) {
    final locale = _ref.read(localeProvider);
    final scoreContext = s.displayScore == null
        ? I18nStrings.t(locale, 'help.sessionNotScored')
        : I18nStrings.t(
            locale,
            'help.sessionScore',
          ).replaceFirst('{score}', '${s.displayScore}');
    final prompt = I18nStrings.t(locale, 'help.sessionPrompt')
        .replaceFirst('{date}', s.date)
        .replaceFirst('{direction}', s.directionLabel(locale))
        .replaceFirst('{scoreContext}', scoreContext);
    return sendMessage(prompt);
  }

  List<Map<String, String>> _apiMessages() {
    return [
      for (final message in state)
        if (!message.isPending)
          {
            'role': message.from == ChatSender.user ? 'user' : 'assistant',
            'content': message.text,
          },
    ];
  }

  void _replaceLatestPending(String text) {
    final index = state.lastIndexWhere((message) => message.isPending);
    if (index < 0) return;
    final updated = [...state];
    updated[index] = ChatMessage(from: ChatSender.ai, text: text);
    state = updated;
  }
}

final chatControllerProvider =
    StateNotifierProvider<ChatController, List<ChatMessage>>(
      (ref) => ChatController(ref),
    );
