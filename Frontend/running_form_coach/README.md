# Running Form Coach Frontend

Running Form Coach is a Flutter client for recording or uploading a running
video, sending it to a compatible analysis API, and reviewing form metrics.
The app supports English and Traditional Chinese.

## Project layout

- `app/` — Flutter application and automated tests
- `app/lib/data/services/` — API configuration and HTTP client
- `app/lib/features/` — user-facing workflows

## Quick start

```shell
cd app
flutter pub get
flutter run
```

The development API defaults to `http://127.0.0.1:8000`. Override it for a
deployed service without editing source code:

```shell
flutter run --dart-define=API_BASE_URL=https://api.example
```

See [SETUP.md](SETUP.md) for platform prerequisites and verification commands.

## Privacy

Videos may contain biometric and location-identifying information. Review the
API operator's retention, access-control, and consent policies before processing
real user recordings. This repository contains no production credentials or
private service endpoints.
