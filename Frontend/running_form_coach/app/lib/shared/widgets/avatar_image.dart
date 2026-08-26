import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Implements the interface's `getAvatarHtml(iconSizeClass)` (script section,
/// ~line 2851): shows the picked photo if there is one, otherwise a
/// fallback person icon. Used on Home's avatar button, Settings' profile
/// row, and the Profile screen's avatar preview.
class AvatarImage extends StatelessWidget {
  const AvatarImage({required this.path, required this.iconSize, this.iconColor = Colors.white, super.key});

  final String? path;
  final double iconSize;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    if (path != null) {
      // On web, image_picker returns a blob: URL (usable via Image.network,
      // not dart:io's File — same platform split as the Record/Preview
      // video playback).
      return kIsWeb
          ? Image.network(path!, fit: BoxFit.cover, width: double.infinity, height: double.infinity)
          : Image.file(File(path!), fit: BoxFit.cover, width: double.infinity, height: double.infinity);
    }
    return Center(child: FaIcon(FontAwesomeIcons.user, size: iconSize, color: iconColor));
  }
}
