import 'package:running_form_coach/data/models/camera_direction.dart';
import 'package:running_form_coach/shared/settings/recording_defaults_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'default capture view restores locally and persists later changes',
    () async {
      SharedPreferences.setMockInitialValues({
        'running_form_coach_default_capture_view': CaptureViewMode.sideLeft.storageValue,
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(recordingDefaultsProvider.notifier);
      await controller.loaded;

      expect(
        container.read(recordingDefaultsProvider).viewMode,
        CaptureViewMode.sideLeft,
      );

      await controller.setViewMode(CaptureViewMode.sideRight);
      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.getString('running_form_coach_default_capture_view'),
        CaptureViewMode.sideRight.storageValue,
      );
    },
  );

  test(
    'Auto Detect is the initial default without a saved preference',
    () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(recordingDefaultsProvider.notifier).loaded;

      expect(
        container.read(recordingDefaultsProvider).viewMode,
        CaptureViewMode.auto,
      );
    },
  );
}
