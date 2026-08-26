import 'dart:typed_data';

import 'package:video_player/video_player.dart';

Future<Duration> probeVideoDurationImpl({
  String? path,
  Uint8List? bytes,
}) async {
  if (path == null && bytes == null) {
    throw ArgumentError('A video path or bytes are required on web.');
  }
  final source = bytes == null
      ? path!
      : Uri.dataFromBytes(bytes, mimeType: 'video/mp4').toString();
  final controller = VideoPlayerController.networkUrl(Uri.parse(source));
  try {
    await controller.initialize();
    return controller.value.duration;
  } finally {
    await controller.dispose();
  }
}
