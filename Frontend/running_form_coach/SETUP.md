# Development setup

## Prerequisites

- Flutter SDK compatible with the version in `app/pubspec.yaml`
- Android Studio or Xcode for mobile targets
- A running analysis API for end-to-end analysis

## Install and run

```shell
cd app
flutter doctor
flutter pub get
flutter run
```

The app connects to `http://127.0.0.1:8000` by default. For an emulator,
physical device, or remote environment, pass a reachable base URL:

```shell
flutter run --dart-define=API_BASE_URL=http://HOST:8000
```

Only use HTTPS for production deployments.

## Verify changes

```shell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Platform-specific signing files and service credentials must remain outside
version control.
