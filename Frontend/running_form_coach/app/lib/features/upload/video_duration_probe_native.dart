import 'dart:io';
import 'dart:typed_data';

import 'package:video_player/video_player.dart';

Future<Duration> probeVideoDurationImpl({
  String? path,
  Uint8List? bytes,
}) async {
  if (path == null) {
    throw ArgumentError('A local video path is required on this platform.');
  }
  final controller = VideoPlayerController.file(File(path));
  try {
    await controller.initialize();
    return controller.value.duration;
  } finally {
    await controller.dispose();
  }
}
