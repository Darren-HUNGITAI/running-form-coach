import 'package:flutter/widgets.dart';

const recordMinimumDuration = Duration(seconds: 10);
const recordMaximumDuration = Duration(seconds: 30);

bool hasMinimumRecordDuration(Duration encodedDuration) =>
    encodedDuration >= recordMinimumDuration;

bool discardsRecordingAttemptForLifecycle(AppLifecycleState state) =>
    switch (state) {
      AppLifecycleState.inactive ||
      AppLifecycleState.hidden ||
      AppLifecycleState.paused ||
      AppLifecycleState.detached => true,
      AppLifecycleState.resumed => false,
    };
