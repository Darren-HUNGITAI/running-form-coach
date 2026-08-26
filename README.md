# Running Form Coach

Running Form Coach is a reference application for reviewing running-form videos. It combines a Flutter client with a FastAPI service that extracts pose landmarks, presents measurements, and generates non-clinical feedback.

This public edition is intentionally self-contained and environment-neutral. It does not include production endpoints, cloud deployment files, credentials, company branding, private planning documents, sample user identities, proprietary media, or bundled pose-model binaries.

> This project is an educational prototype, not a medical device. Its measurements and synthetic demo score bands are not clinically validated and must not be used for diagnosis, treatment, or injury-prevention decisions.

## Repository layout

- `Backend/` — FastAPI API, pose-processing pipeline, database models, and tests.
- `Frontend/running_form_coach/app/` — Flutter application and tests.
- `SECURITY.md` — security scope and responsible-reporting guidance.
- `THIRD_PARTY_NOTICES.md` — bundled and optional third-party components.

Deployment automation and organization-specific architecture are deliberately excluded from this public repository.

## Prerequisites

- Python 3.11 or newer
- A MySQL-compatible database
- Flutter with a Dart SDK compatible with `Frontend/running_form_coach/app/pubspec.yaml`
- Compatible MediaPipe Pose Landmarker model files; see `Backend/models/README.md`

## Backend setup

```powershell
cd Backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env
```

Edit `.env` for your local database and optional integrations, then start the API:

```powershell
python -m uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

The service will not contact an LLM unless `LLM_API_URL`, `LLM_MODEL`, and `LLM_API_KEY` are all configured. Do not put real secrets in tracked files.

## Flutter setup

```powershell
cd Frontend\running_form_coach\app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

For Android emulators, use a host address reachable from the emulator instead of `127.0.0.1` when necessary.

## Configuration

Backend settings are loaded from environment variables:

| Variable | Purpose |
| --- | --- |
| `DB_HOST` | MySQL host; use a local or explicitly authorized host |
| `DB_USER` | Database user |
| `DB_PASSWORD` | Database password |
| `DB_NAME` | Database name |
| `CORS_ORIGINS` | Comma-separated allowed browser origins |
| `MAX_UPLOAD_BYTES` | Maximum accepted upload size |
| `HOST` | API bind address; defaults to local-only `127.0.0.1` |
| `LLM_API_URL` | Optional OpenAI-compatible chat-completions endpoint |
| `LLM_MODEL` | Optional model identifier |
| `LLM_API_KEY` | Optional API key |
| `ANALYSIS_VIDEO_DIR` | Local directory for generated analysis clips |
| `IMPROVEMENT_VIDEO_DIR` | Optional directory for user-supplied exercise media |

The Flutter client reads `API_BASE_URL` from `--dart-define` and otherwise uses the local development API.

## Tests

```powershell
cd Backend
python -m pip install -r requirements-dev.txt
python -m pytest
```

```powershell
cd Frontend\running_form_coach\app
flutter analyze
flutter test
```

Model-dependent integration tests may require locally downloaded model files or ignored fixture videos.

## Security and privacy

This repository is a development reference and is not production-ready. Before exposing it to a network, add an identity provider, per-resource authorization, rate limiting, malware/content validation, encrypted storage, retention controls, audit logging, and a deployment-specific secrets manager. Never point a public demo at production data or services.

Uploaded videos and biometric-like pose data can be sensitive. Use synthetic or consented test footage, keep local artifacts out of version control, and define a deletion policy before collecting any real recordings.

## Media and models

Custom photos, exercise animations, brand artwork, and pose-model binaries are not included. This avoids publishing assets with unknown redistribution rights or embedded metadata. Bring your own appropriately licensed files only where the local README files describe them.

## License

No project-wide open-source license is included. Public visibility alone does not grant permission to copy, modify, or redistribute the project. Third-party components remain subject to their own licenses.
