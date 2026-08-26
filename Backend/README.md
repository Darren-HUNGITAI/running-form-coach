# Backend folders

This directory contains the FastAPI service and the running-analysis runtime.

| Path | Purpose | Required in deployment |
| --- | --- | --- |
| `main.py` | FastAPI entry point and HTTP routes | Yes |
| `pose_video_gate.py` | Video decoding, MediaPipe extraction, and view routing | Yes |
| `running_metrics/` | Side/rear metric algorithms | Yes |
| `services/` | LLM chat and report services | Yes |
| `models/` | Optional local MediaPipe model assets | No; analysis returns unavailable when absent |
| `assets/improvement_videos/` | Optional exercise GIFs | No; known clips return a typed unavailable response when absent |
| `improvement_video_manifest.json` | Stable clip ID to GIF path contract | Yes |
| `tests/` | Automated tests and deterministic fixtures | No at runtime; keep in Git |
| `requirements.txt` | Pinned runtime dependencies | Install for deployment |
| `requirements-dev.txt` | Runtime dependencies plus test tooling | Install for development |
| `.env` | Local credentials and environment configuration | Local only; never commit |

Install the development dependencies with:

```powershell
python -m pip install -r requirements-dev.txt
```

Run the backend from this directory so the top-level module imports resolve:

```powershell
cd Backend
python -m uvicorn main:app --host 127.0.0.1 --port 8000
```

Local development serves improvement exercise clips from
`Backend/assets/improvement_videos` when present. Set `IMPROVEMENT_VIDEO_DIR`
to another local directory when using separately licensed media. The manifest
contains only a neutral clip-ID-to-relative-path mapping.

The LLM integration is disabled unless `LLM_API_URL`, `LLM_MODEL`, and
`LLM_API_KEY` are all set. No remote LLM request is made when any value is
missing. Configure explicit browser origins with the comma-separated
`CORS_ORIGINS`; wildcard origins are rejected. `MAX_UPLOAD_BYTES` controls the
streaming upload limit and defaults to 100 MiB.

Run the automated backend tests with:

```powershell
cd Backend
python -m pytest tests -q
```

Optional real rear-view regression videos stay outside Git. Point the test at
their directory with `REAR_VIDEO_FIXTURES`; otherwise it checks the ignored
repository-local `Backend/tests/fixtures/videos/rear/` directory.
