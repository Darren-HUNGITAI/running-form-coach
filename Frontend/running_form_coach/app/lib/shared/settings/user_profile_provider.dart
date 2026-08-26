import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Locally stored display profile used by the demo application.
/// (script section, ~line 2849). `avatarPath` is a local file path (mobile)
/// rather than a data URL — same concept (locally-held photo), different
/// storage since Flutter has real file access.
class UserProfile {
  const UserProfile({this.name = 'Demo User', this.email = 'demo@example.invalid', this.avatarPath});

  final String name;
  final String email;
  final String? avatarPath;

  String get firstName => name.split(' ').first;

  UserProfile copyWith({String? name, String? email, String? avatarPath}) {
    return UserProfile(name: name ?? this.name, email: email ?? this.email, avatarPath: avatarPath ?? this.avatarPath);
  }
}

final userProfileProvider = StateProvider<UserProfile>((ref) => const UserProfile());
