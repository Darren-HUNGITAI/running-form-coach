import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/theme.dart';
import '../../data/models/camera_direction.dart';
import '../../shared/navigation/result_params_provider.dart';
import '../../shared/navigation/app_shell.dart';
import 'upload_controller.dart';

/// Implements the interface's `#screen-upload` (lines ~481-564).
class UploadScreen extends ConsumerWidget {
  const UploadScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AppScreen>(currentScreenProvider, (previous, next) {
      if (next == AppScreen.upload && previous != AppScreen.upload) {
        ref.read(uploadControllerProvider.notifier).reset();
      }
    });

    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final state = ref.watch(uploadControllerProvider);
    final durationErrorText = switch (state.durationError) {
      UploadDurationError.tooShort => t('upload.durationTooShort'),
      UploadDurationError.unreadable => t('upload.durationUnreadable'),
      null => null,
    };
    final selectionErrorText = switch (state.selectionError) {
      UploadSelectionError.cancelled => t('upload.selectionCancelled'),
      UploadSelectionError.noFileSelected => t('upload.noFileSelected'),
      UploadSelectionError.pickerUnavailable => t('upload.pickerUnavailable'),
      UploadSelectionError.unreadable => t('upload.selectionUnreadable'),
      null => null,
    };

    return Scaffold(
      backgroundColor: tokens.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () =>
                        ref.read(currentScreenProvider.notifier).state =
                            AppScreen.home,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: tokens.surfaceChip,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: FaIcon(
                          FontAwesomeIcons.arrowLeft,
                          size: 14,
                          color: tokens.textMuted3,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    t('upload.title'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: tokens.ink,
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: tokens.borderLight),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!state.hasFile)
                      _Dropzone(
                        t: t,
                        tokens: tokens,
                        error: durationErrorText ?? selectionErrorText,
                      )
                    else
                      _SelectedFileCard(
                        state: state,
                        tokens: tokens,
                        durationErrorText: durationErrorText,
                      ),
                    if (state.hasFile) ...[
                      const SizedBox(height: 16),
                      _DetectedDirectionCard(
                        t: t,
                        tokens: tokens,
                        state: state,
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      t('upload.guidelinesTitle').toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.textMuted,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      t('upload.guidelinesIntro'),
                      style: TextStyle(fontSize: 12, color: tokens.textMuted2),
                    ),
                    const SizedBox(height: 12),
                    for (final key in [
                      'upload.guideline1',
                      'upload.guideline2',
                      'upload.guideline3',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: tokens.borderC),
                          ),
                          child: Row(
                            children: [
                              const FaIcon(
                                FontAwesomeIcons.check,
                                size: 13,
                                color: Color(0xFF10B981),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  t(key),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textMuted3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Container(height: 1, color: tokens.borderLight),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: _StartAnalysisButton(
                enabled: state.isReadyForTrim,
                label: t('upload.startAnalysis'),
                // the interface: `goToAnalyzing(detected-direction-text.textContent)`.
                // Routes through the Trim screen first (new — not in
                // the interface) instead of straight to Analyzing.
                onTap: () {
                  // IgnorePointer 是正常互動的第一道保護；這個檢查則避免
                  // 未來改動 UI 後，尚未讀完的檔案被意外送入後續流程。
                  if (!state.isReadyForTrim) return;
                  ref.read(resultParamsProvider.notifier).state = ResultParams(
                    captureViewMode: state.detectedViewMode,
                    videoPath: state.filePath,
                    videoBytes: state.fileBytes,
                    sourceScreen: AppScreen.upload,
                  );
                  ref.read(currentScreenProvider.notifier).state =
                      AppScreen.trim;
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dropzone extends ConsumerWidget {
  const _Dropzone({required this.t, required this.tokens, this.error});

  final String Function(String) t;
  final AppColorTokens tokens;
  final String? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => ref.read(uploadControllerProvider.notifier).pickFile(),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
        decoration: BoxDecoration(
          color: tokens.primary50.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppBrandColors.primary.withValues(alpha: 0.4),
            width: 2,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Center(
                child: FaIcon(
                  FontAwesomeIcons.cloudArrowUp,
                  size: 24,
                  color: AppBrandColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              t('upload.tapToSelect'),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: tokens.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              t('upload.dragDrop'),
              style: TextStyle(fontSize: 12, color: tokens.textMuted2),
            ),
            const SizedBox(height: 12),
            Text(
              t('upload.fileSpec'),
              style: TextStyle(fontSize: 10, color: tokens.textMuted),
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(
                error!,
                style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SelectedFileCard extends ConsumerWidget {
  const _SelectedFileCard({
    required this.state,
    required this.tokens,
    required this.durationErrorText,
  });

  final UploadState state;
  final AppColorTokens tokens;
  final String? durationErrorText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderC),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFF0B1620),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Opacity(
                      opacity: 0.15,
                      child: FaIcon(
                        FontAwesomeIcons.person,
                        size: 28,
                        color: Colors.white,
                      ),
                    ),
                    const FaIcon(
                      FontAwesomeIcons.play,
                      size: 13,
                      color: Colors.white,
                    ),
                    Positioned(
                      bottom: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          state.durationText,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.fileName ?? '',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state.fileSizeText,
                      style: TextStyle(fontSize: 12, color: tokens.textMuted),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    ref.read(uploadControllerProvider.notifier).removeFile(),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: tokens.surfaceChip,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: FaIcon(
                      FontAwesomeIcons.trashCan,
                      size: 12,
                      color: tokens.textMuted2,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (state.isProbingDuration) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppBrandColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  I18nStrings.t(
                    ref.watch(localeProvider),
                    'upload.readingVideo',
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ],
          if (!state.isProbingDuration && state.durationError != null) ...[
            const SizedBox(height: 10),
            Text(
              durationErrorText!,
              style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
            ),
          ],
          if (!state.isProbingDuration && state.durationError == null) ...[
            const SizedBox(height: 10),
            Text(
              I18nStrings.t(ref.watch(localeProvider), 'upload.videoReady'),
              style: const TextStyle(fontSize: 12, color: Color(0xFF059669)),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetectedDirectionCard extends ConsumerWidget {
  const _DetectedDirectionCard({
    required this.t,
    required this.tokens,
    required this.state,
  });

  final String Function(String) t;
  final AppColorTokens tokens;
  final UploadState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(uploadControllerProvider.notifier);
    final locale = ref.watch(localeProvider);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.primary50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.primary100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: FaIcon(
                    FontAwesomeIcons.wandMagicSparkles,
                    size: 13,
                    color: AppBrandColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('upload.autoDetected').toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: tokens.textMuted2,
                      ),
                    ),
                    Text(
                      state.detectedViewMode.label(locale),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: tokens.ink,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: notifier.toggleDirectionOverride,
                child: Text(
                  t('common.change'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppBrandColors.primary,
                  ),
                ),
              ),
            ],
          ),
          if (state.showDirectionOverride) ...[
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - 8) / 2;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in captureViewModeOptions)
                      SizedBox(
                        width: width,
                        child: _DirectionPill(
                          label: option.label(locale),
                          active: state.detectedViewMode == option.mode,
                          onTap: () => notifier.setViewMode(option.mode),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _DirectionPill extends StatelessWidget {
  const _DirectionPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppBrandColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? AppBrandColors.primary : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}

class _StartAnalysisButton extends StatelessWidget {
  const _StartAnalysisButton({
    required this.enabled,
    required this.label,
    required this.onTap,
  });

  final bool enabled;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: IgnorePointer(
        ignoring: !enabled,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              gradient: AppBrandColors.gradientHeader,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                const FaIcon(
                  FontAwesomeIcons.arrowRight,
                  size: 12,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
