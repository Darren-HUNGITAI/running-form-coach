import 'dart:typed_data';

import 'video_duration_probe_stub.dart'
    if (dart.library.html) 'video_duration_probe_web.dart'
    if (dart.library.io) 'video_duration_probe_native.dart';

Future<Duration> probeVideoDuration({String? path, Uint8List? bytes}) =>
    probeVideoDurationImpl(path: path, bytes: bytes);
