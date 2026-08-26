import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/i18n/i18n_strings.dart';
import '../../../core/i18n/locale_provider.dart';
import '../../../core/theme/colors.dart';
import '../record_controller.dart';

/// Implements the interface's `#record-guidelines-modal` (lines ~407-434).
class RecordGuidelinesModal extends ConsumerWidget {
  const RecordGuidelinesModal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    final dontShow = ref.watch(recordControllerProvider.select((s) => s.dontShowGuidelinesChecked));
    final controller = ref.read(recordControllerProvider.notifier);

    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.6),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Center(
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 384),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(t('record.guidelinesTitle'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0B2530))),
                    ),
                    GestureDetector(
                      onTap: controller.closeGuidelines,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
                        child: const Center(child: FaIcon(FontAwesomeIcons.xmark, size: 14, color: Color(0xFF64748B))),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final key in ['record.guideline1', 'record.guideline2', 'record.guideline3'])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: FaIcon(FontAwesomeIcons.circleCheck, size: 14, color: AppBrandColors.primary),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(t(key), style: const TextStyle(fontSize: 12, color: Color(0xFF475569), height: 1.4)),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () => controller.setDontShowGuidelinesChecked(!dontShow),
                  child: Row(
                    children: [
                      Checkbox(
                        value: dontShow,
                        onChanged: (v) => controller.setDontShowGuidelinesChecked(v ?? false),
                        activeColor: AppBrandColors.primary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      const SizedBox(width: 4),
                      Text(t('record.guidelinesDontShow'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: controller.closeGuidelines,
                  child: Container(
                    width: double.infinity,
                    height: 44,
                    decoration: BoxDecoration(gradient: AppBrandColors.gradientHeader, borderRadius: BorderRadius.circular(12)),
                    child: Center(
                      child: Text(t('record.guidelinesGotIt'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
