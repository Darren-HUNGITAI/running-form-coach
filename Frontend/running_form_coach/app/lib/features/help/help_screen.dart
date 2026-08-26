import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/theme.dart';
import '../../data/mock/sessions_mock.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import 'faq_data.dart';
import 'help_controller.dart';
import 'widgets/faq_item.dart';
import 'widgets/session_picker_sheet.dart';

/// Implements the interface's `#screen-help` (lines ~1233-1437).
class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final tab = ref.watch(helpTabProvider);
    final pickerOpen = ref.watch(sessionPickerOpenProvider);

    return Scaffold(
      backgroundColor: tokens.surfaceAlt,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  color: tokens.surface,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t('home.helpCenter'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: tokens.ink,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: tokens.surfaceChip,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _SegTab(
                                label: t('help.userGuide'),
                                active: tab == HelpTab.guide,
                                onTap: () =>
                                    ref.read(helpTabProvider.notifier).state =
                                        HelpTab.guide,
                              ),
                            ),
                            Expanded(
                              child: _SegTab(
                                label: t('help.aiAssistant'),
                                active: tab == HelpTab.chat,
                                onTap: () {
                                  ref.read(helpTabProvider.notifier).state =
                                      HelpTab.chat;
                                  ref
                                      .read(chatControllerProvider.notifier)
                                      .reset();
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(height: 1, color: tokens.borderLight),
                Expanded(
                  child: tab == HelpTab.guide
                      ? const _GuidePanel()
                      : const _ChatPanel(),
                ),
                const AppBottomNav(),
              ],
            ),
          ),
          if (pickerOpen) const SessionPickerSheet(),
        ],
      ),
    );
  }
}

class _SegTab extends StatelessWidget {
  const _SegTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? tokens.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? tokens.ink : tokens.textMuted2,
          ),
        ),
      ),
    );
  }
}

class _GuidePanel extends ConsumerWidget {
  const _GuidePanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final section in faqSections) ...[
            Text(
              t(section.titleKey).toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.textMuted,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            for (final entry in section.entries) ...[
              FaqItemWidget(
                question: t(entry.questionKey),
                answer: t(entry.answerKey),
              ),
              if (entry != section.entries.last) const SizedBox(height: 8),
            ],
            if (section != faqSections.last) const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}

class _ChatPanel extends ConsumerStatefulWidget {
  const _ChatPanel();

  @override
  ConsumerState<_ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends ConsumerState<_ChatPanel> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send([String? text]) {
    final value = text ?? _inputController.text;
    if (value.trim().isEmpty) return;
    ref.read(chatControllerProvider.notifier).sendMessage(value);
    _inputController.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final messages = ref.watch(chatControllerProvider);

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            children: [
              for (var i = 0; i < messages.length; i++) ...[
                _ChatBubble(tokens: tokens, message: messages[i]),
                if (i != messages.length - 1) const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _SuggestedChip(
                  icon: FontAwesomeIcons.chartSimple,
                  label: t('help.explainLastSession'),
                  onTap: () {
                    final sessions = ref.read(sessionHistoryProvider);
                    if (sessions.isNotEmpty) {
                      ref
                          .read(chatControllerProvider.notifier)
                          .askAboutSession(sessions.first);
                    }
                  },
                ),
                const SizedBox(width: 8),
                _SuggestedChip(
                  label: t('help.scoreQuestion'),
                  onTap: () => _send(t('help.scorePrompt')),
                ),
                const SizedBox(width: 8),
                _SuggestedChip(
                  label: t('help.angleQuestion'),
                  onTap: () => _send(t('help.anglePrompt')),
                ),
                const SizedBox(width: 8),
                _SuggestedChip(
                  label: t('help.uploadQuestion'),
                  onTap: () => _send(t('help.uploadPrompt')),
                ),
              ],
            ),
          ),
        ),
        Container(height: 1, color: tokens.borderLight),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Row(
            children: [
              GestureDetector(
                onTap: () =>
                    ref.read(sessionPickerOpenProvider.notifier).state = true,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tokens.primary50,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: FaIcon(
                      FontAwesomeIcons.paperclip,
                      size: 15,
                      color: AppBrandColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _inputController,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: t('help.askPlaceholder'),
                    hintStyle: TextStyle(fontSize: 13, color: tokens.textMuted),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    filled: true,
                    fillColor: tokens.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(color: tokens.borderC),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(color: tokens.borderC),
                    ),
                  ),
                  style: TextStyle(fontSize: 13, color: tokens.ink),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _send(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: AppBrandColors.gradientHeader,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: FaIcon(
                      FontAwesomeIcons.paperPlane,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SuggestedChip extends StatelessWidget {
  const _SuggestedChip({required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback onTap;
  final FaIconData? icon;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFEEF2FF),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFFE0E7FF)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              FaIcon(icon, size: 11, color: AppBrandColors.primary),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppBrandColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.tokens, required this.message});

  final AppColorTokens tokens;
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isAi = message.from == ChatSender.ai;
    if (isAi) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: AppBrandColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: FaIcon(
                FontAwesomeIcons.robot,
                size: 11,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.surface,
                border: Border.all(color: tokens.borderC),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                  bottomLeft: Radius.circular(4),
                ),
              ),
              child: Text(
                message.text,
                style: TextStyle(
                  fontSize: 12,
                  color: tokens.textMuted4,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: AppBrandColors.gradientHeader,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Text(
          message.text,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}
