import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/i18n/i18n_strings.dart';
import '../../core/i18n/locale_provider.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/theme.dart';
import '../../shared/navigation/app_shell.dart';
import '../../shared/settings/user_profile_provider.dart';
import '../../shared/widgets/avatar_image.dart';

/// Implements the interface's `#screen-profile` (lines ~1003-1044).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  String? _lastSyncedName;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(userProfileProvider);
    _nameController = TextEditingController(text: profile.name);
    _emailController = TextEditingController(text: profile.email);
    _lastSyncedName = profile.name;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800, maxHeight: 800);
    if (file == null) return;
    ref.read(userProfileProvider.notifier).state = ref.read(userProfileProvider).copyWith(avatarPath: file.path);
  }

  void _save() {
    final current = ref.read(userProfileProvider);
    final name = _nameController.text.trim().isEmpty ? current.name : _nameController.text.trim();
    final email = _emailController.text.trim().isEmpty ? current.email : _emailController.text.trim();
    ref.read(userProfileProvider.notifier).state = current.copyWith(name: name, email: email);
    ref.read(currentScreenProvider.notifier).state = AppScreen.settings;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final locale = ref.watch(localeProvider);
    String t(String key) => I18nStrings.t(locale, key);
    // the interface re-populates the name/email inputs every time the Profile
    // screen is opened (see `showScreen`'s `screen-profile` special case) —
    // resync the text fields if the stored profile changed elsewhere.
    final profile = ref.watch(userProfileProvider);
    if (profile.name != _lastSyncedName) {
      _nameController.text = profile.name;
      _lastSyncedName = profile.name;
    }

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
                    onTap: () => ref.read(currentScreenProvider.notifier).state = AppScreen.settings,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(color: tokens.surfaceChip, shape: BoxShape.circle),
                      child: Center(child: FaIcon(FontAwesomeIcons.arrowLeft, size: 14, color: tokens.textMuted3)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(t('profile.title'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: tokens.ink)),
                ],
              ),
            ),
            Container(height: 1, color: tokens.borderLight),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickAvatar,
                      child: Stack(
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(color: tokens.primary50, shape: BoxShape.circle),
                            child: ClipOval(child: AvatarImage(path: profile.avatarPath, iconSize: 40, iconColor: AppBrandColors.primary)),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(color: AppBrandColors.primary, shape: BoxShape.circle, border: Border.all(color: tokens.surface, width: 2)),
                              child: const Center(child: FaIcon(FontAwesomeIcons.camera, size: 12, color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(t('profile.tapToChange'), style: TextStyle(fontSize: 12, color: tokens.textMuted)),
                    const SizedBox(height: 32),
                    _Field(tokens: tokens, label: t('profile.name'), controller: _nameController),
                    const SizedBox(height: 16),
                    _Field(tokens: tokens, label: t('profile.email'), controller: _emailController, keyboardType: TextInputType.emailAddress),
                  ],
                ),
              ),
            ),
            Container(height: 1, color: tokens.borderLight),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: GestureDetector(
                onTap: _save,
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(gradient: AppBrandColors.gradientHeader, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(t('profile.saveChanges'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                      const SizedBox(width: 8),
                      const FaIcon(FontAwesomeIcons.check, size: 12, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.tokens, required this.label, required this.controller, this.keyboardType});

  final AppColorTokens tokens;
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: tokens.textMuted, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(fontSize: 14, color: tokens.ink),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: tokens.borderC)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: tokens.borderC)),
            focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: AppBrandColors.primary)),
          ),
        ),
      ],
    );
  }
}
