import '../../core/i18n/i18n_strings.dart';

enum CaptureViewMode { auto, posterior, sideLeft, sideRight }

extension CaptureViewModeContract on CaptureViewMode {
  String get labelKey => switch (this) {
    CaptureViewMode.auto => 'capture.autoLabel',
    CaptureViewMode.posterior => 'capture.posteriorLabel',
    CaptureViewMode.sideLeft => 'capture.sideLeftLabel',
    CaptureViewMode.sideRight => 'capture.sideRightLabel',
  };

  String get subtitleKey => switch (this) {
    CaptureViewMode.auto => 'capture.autoSubtitle',
    CaptureViewMode.posterior => 'capture.posteriorSubtitle',
    CaptureViewMode.sideLeft => 'capture.sideLeftSubtitle',
    CaptureViewMode.sideRight => 'capture.sideRightSubtitle',
  };

  String label(AppLocale locale) => I18nStrings.t(locale, labelKey);
  String subtitle(AppLocale locale) => I18nStrings.t(locale, subtitleKey);

  String get backendView => switch (this) {
    CaptureViewMode.auto => 'auto',
    CaptureViewMode.posterior => 'rear',
    CaptureViewMode.sideLeft || CaptureViewMode.sideRight => 'side',
  };

  String? get facing => switch (this) {
    CaptureViewMode.sideLeft => 'left',
    CaptureViewMode.sideRight => 'right',
    CaptureViewMode.auto || CaptureViewMode.posterior => null,
  };

  String get storageValue => name;
}

CaptureViewMode captureViewModeFromStorage(String? value) {
  return CaptureViewMode.values.firstWhere(
    (mode) => mode.storageValue == value,
    orElse: () => CaptureViewMode.auto,
  );
}

CaptureViewMode captureViewModeFromViewType(String? value) {
  return switch (value) {
    'rear' => CaptureViewMode.posterior,
    'side_left' => CaptureViewMode.sideLeft,
    'side_right' => CaptureViewMode.sideRight,
    _ => throw FormatException('Unsupported resolved view_type: $value'),
  };
}

class CameraDirectionOption {
  const CameraDirectionOption({
    required this.mode,
    required this.icon,
    required this.mirrored,
  });

  final CaptureViewMode mode;
  final String icon;
  final bool mirrored;

  String label(AppLocale locale) => mode.label(locale);
  String subtitle(AppLocale locale) => mode.subtitle(locale);
}

const List<CameraDirectionOption> captureViewModeOptions = [
  CameraDirectionOption(
    mode: CaptureViewMode.auto,
    icon: 'fa-wand-magic-sparkles',
    mirrored: false,
  ),
  CameraDirectionOption(
    mode: CaptureViewMode.posterior,
    icon: 'fa-person',
    mirrored: false,
  ),
  CameraDirectionOption(
    mode: CaptureViewMode.sideLeft,
    icon: 'fa-person-running',
    mirrored: true,
  ),
  CameraDirectionOption(
    mode: CaptureViewMode.sideRight,
    icon: 'fa-person-running',
    mirrored: false,
  ),
];

const cameraDirectionOptions = captureViewModeOptions;
