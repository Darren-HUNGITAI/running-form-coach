import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/navigation/app_shell.dart';
import 'record_controller.dart';
import 'record_attempt_policy.dart';
import 'widgets/angle_selection_step.dart';
import 'widgets/camera_step.dart';
import 'widgets/preview_step.dart';

/// Implements the interface's `#screen-record` (lines ~270-479): a 3-sub-step
/// flow (angle selection → camera viewfinder → preview/save). No bottom nav
/// on this screen in the original — it's a focused full-screen flow.
///
/// Because [AppShell] uses `IndexedStack` (every screen stays mounted, per
/// the project's decision to mirror the interface's show/hide model exactly),
/// `initState` only ever runs once for the whole app lifetime — it is NOT
/// the right place for "reset when this screen becomes active" logic
/// (the interface's `showScreen()` re-runs `applyRecordingDefaults()` on every
/// visit). Use `ref.listen` on [currentScreenProvider] instead; every screen
/// with on-enter reset behavior should follow this same pattern.
class RecordScreen extends ConsumerStatefulWidget {
  const RecordScreen({super.key});

  @override
  ConsumerState<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends ConsumerState<RecordScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (ref.read(currentScreenProvider) != AppScreen.record ||
        !discardsRecordingAttemptForLifecycle(lifecycleState)) {
      return;
    }
    unawaited(
      ref.read(recordControllerProvider.notifier).abandonRecordingFlow(),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AppScreen>(currentScreenProvider, (previous, next) {
      if (next == AppScreen.record && previous != AppScreen.record) {
        unawaited(ref.read(recordControllerProvider.notifier).applyDefaults());
      } else if (previous == AppScreen.record && next != AppScreen.trim) {
        unawaited(
          ref.read(recordControllerProvider.notifier).abandonRecordingFlow(),
        );
      }
    });

    final subStep = ref.watch(
      recordControllerProvider.select((s) => s.subStep),
    );

    return Scaffold(
      body: switch (subStep) {
        RecordSubStep.angle => const AngleSelectionStep(),
        RecordSubStep.camera => const CameraStep(),
        RecordSubStep.preview => const PreviewStep(),
      },
    );
  }
}
