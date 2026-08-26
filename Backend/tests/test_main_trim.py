import asyncio
import json
import os
import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from io import BytesIO
from pathlib import Path
from unittest.mock import AsyncMock, patch
from uuid import UUID

from fastapi import HTTPException, UploadFile
from fastapi.exceptions import RequestValidationError

os.environ.setdefault("DB_USER", "test-user")
os.environ.setdefault("DB_PASSWORD", "test-password")
os.environ.setdefault("DB_NAME", "test-database")

import main
from video_trim import AnalysisWindow


class _FakeDatabase:
    def add(self, record):
        if isinstance(record, main.AnalysisHistory):
            self.history = record
        elif isinstance(record, main.CaptureViewResolutionAudit):
            self.capture_view_audit = record

    def commit(self):
        pass

    def refresh(self, history):
        history.id = 1
        if history.created_at is None:
            history.created_at = datetime.now(timezone.utc)

    def rollback(self):
        pass


class _HistoryQuery:
    def __init__(self, histories):
        self._histories = histories

    def filter(self, *_args):
        return self

    def order_by(self, *_args):
        return self

    def all(self):
        return self._histories

    def first(self):
        return self._histories[0] if self._histories else None


class _HistoryDatabase:
    def __init__(self, histories):
        self._histories = histories

    def query(self, _model):
        return _HistoryQuery(self._histories)


class HistoryVideoContractTests(unittest.TestCase):
    def test_history_returns_an_available_analysis_video(self):
        now = datetime.now(timezone.utc)
        video_id = UUID("12345678-1234-5678-1234-567812345678")
        history = main.AnalysisHistory(
            id=7,
            user_id="installation-id",
            view_type="rear",
            metrics_json={},
            ai_report_text_zh="中文報告",
            ai_report_text_en="English report",
            analysis_video_id=video_id.hex,
            analysis_video_expires_at=now + timedelta(hours=1),
            created_at=now,
        )

        with tempfile.TemporaryDirectory() as output_directory:
            Path(output_directory, f"{video_id.hex}.mp4").write_bytes(b"video")
            with patch("main.ANALYSIS_VIDEO_DIR", Path(output_directory)):
                response = main.get_history(
                    "installation-id",
                    db=_HistoryDatabase([history]),
                )

        item = response["items"][0]
        self.assertEqual(item["report_zh"], "中文報告")
        self.assertEqual(item["report_en"], "English report")
        self.assertNotIn("ai_report", item)
        self.assertEqual(item["analysis_video_status"], "available")
        self.assertEqual(
            item["analysis_video_url"],
            f"/api/analysis-videos/{video_id}",
        )
        self.assertEqual(
            item["analysis_video_expires_at"],
            history.analysis_video_expires_at.isoformat(),
        )

    def test_history_marks_an_expired_analysis_video_without_a_url(self):
        now = datetime.now(timezone.utc)
        video_id = UUID("87654321-4321-8765-4321-876543218765")
        history = main.AnalysisHistory(
            id=8,
            user_id="installation-id",
            view_type="rear",
            metrics_json={},
            ai_report_text_zh="中文報告",
            ai_report_text_en="English report",
            analysis_video_id=video_id.hex,
            analysis_video_expires_at=now - timedelta(minutes=1),
            created_at=now - timedelta(hours=24, minutes=1),
        )

        with tempfile.TemporaryDirectory() as output_directory:
            Path(output_directory, f"{video_id.hex}.mp4").write_bytes(b"video")
            with patch("main.ANALYSIS_VIDEO_DIR", Path(output_directory)):
                response = main.get_history(
                    "installation-id",
                    db=_HistoryDatabase([history]),
                )

        item = response["items"][0]
        self.assertEqual(item["analysis_video_status"], "expired")
        self.assertIsNone(item["analysis_video_url"])


class AnalyzeRunningVideoTrimTests(unittest.TestCase):
    def test_framework_validation_errors_use_the_stable_error_contract(self):
        response = asyncio.run(
            main.request_validation_exception_handler(
                None,
                RequestValidationError([]),
            )
        )

        self.assertEqual(response.status_code, 422)
        self.assertEqual(
            json.loads(response.body),
            {"code": "request_validation_failed", "params": {}},
        )

    def test_analysis_video_retention_is_fixed_at_exactly_24_hours(self):
        self.assertEqual(main.ANALYSIS_VIDEO_RETENTION, timedelta(hours=24))

    def test_streaming_upload_over_limit_returns_typed_413(self):
        upload = UploadFile(filename="run.mp4", file=BytesIO(b"12345"))

        with patch("main.MAX_UPLOAD_BYTES", 4):
            with self.assertRaises(HTTPException) as raised:
                asyncio.run(main._save_upload_to_tempfile(upload))

        self.assertEqual(raised.exception.status_code, 413)
        self.assertEqual(
            raised.exception.detail,
            {
                "code": "analysis_video_too_large",
                "params": {"max_bytes": 4},
            },
        )

    def test_cors_configuration_rejects_wildcard_origins(self):
        for configured_value in ("*", "https://*.example.com"):
            with self.subTest(configured_value=configured_value):
                with patch.dict(os.environ, {"CORS_ORIGINS": configured_value}):
                    with self.assertRaisesRegex(RuntimeError, "explicit origins"):
                        main._configured_cors_origins()

    def test_cors_configuration_defaults_to_local_development_origins(self):
        with patch.dict(os.environ, {"CORS_ORIGINS": ""}):
            origins = main._configured_cors_origins()

        self.assertEqual(origins, list(main.DEFAULT_CORS_ORIGINS))
        self.assertNotIn("*", origins)

    def test_operational_errors_expose_a_stable_code_and_params(self):
        upload = UploadFile(filename="run.mp4", file=BytesIO(b"video"))

        with self.assertRaises(HTTPException) as raised:
            asyncio.run(
                main.analyze_running_video(
                    view="side",
                    facing="left",
                    video=upload,
                    user_id="   ",
                    db=_FakeDatabase(),
                )
            )

        self.assertEqual(raised.exception.status_code, 422)
        self.assertEqual(
            raised.exception.detail,
            {"code": "analysis_user_id_required", "params": {}},
        )

    def test_missing_pose_model_returns_typed_unavailable_response(self):
        with tempfile.NamedTemporaryFile(delete=False, suffix=".mp4") as video:
            temp_path = Path(video.name)
        upload = UploadFile(filename="run.mp4", file=BytesIO(b"video"))

        with (
            patch(
                "main._save_upload_to_tempfile",
                new=AsyncMock(return_value=temp_path),
            ),
            patch("main._video_duration_seconds", return_value=10),
            patch(
                "main.analyze_video",
                side_effect=main.PoseModelUnavailableError("model is unavailable"),
            ),
        ):
            with self.assertRaises(HTTPException) as raised:
                asyncio.run(
                    main.analyze_running_video(
                        view="side",
                        facing="left",
                        video=upload,
                        user_id="test-user",
                        trim_start_seconds=0,
                        trim_end_seconds=10,
                        db=_FakeDatabase(),
                    )
                )

        self.assertEqual(raised.exception.status_code, 503)
        self.assertEqual(
            raised.exception.detail,
            {"code": "analysis_model_unavailable", "params": {}},
        )

    def test_manual_side_view_requires_an_explicit_facing_direction(self):
        upload = UploadFile(filename="side-run.mp4", file=BytesIO(b"video"))

        with patch("main._save_upload_to_tempfile", new=AsyncMock()) as save:
            with self.assertRaises(HTTPException) as raised:
                asyncio.run(
                    main.analyze_running_video(
                        view="side",
                        video=upload,
                        user_id="test-user",
                        trim_start_seconds=0,
                        trim_end_seconds=20,
                        db=_FakeDatabase(),
                    )
                )

        self.assertEqual(raised.exception.status_code, 422)
        self.assertEqual(
            raised.exception.detail,
            {
                "code": "analysis_invalid_facing",
                "params": {"view": "side", "facing": None},
            },
        )
        save.assert_not_awaited()

    def test_expired_analysis_video_is_deleted(self):
        video_id = UUID("12345678-1234-5678-1234-567812345678")
        with tempfile.TemporaryDirectory() as output_directory:
            video_path = Path(output_directory) / f"{video_id.hex}.mp4"
            video_path.write_bytes(b"expired-video")
            os.utime(video_path, (100, 100))

            with (
                patch("main.ANALYSIS_VIDEO_DIR", Path(output_directory)),
                patch(
                    "main.time.time",
                    return_value=100
                    + main.ANALYSIS_VIDEO_RETENTION.total_seconds()
                    + 1,
                ),
                self.assertRaises(HTTPException) as raised,
            ):
                main.get_analysis_video(video_id, db=_HistoryDatabase([]))

            self.assertEqual(raised.exception.status_code, 404)
            self.assertFalse(video_path.exists())

    def test_video_endpoint_rejects_an_expired_history_clip(self):
        now = datetime.now(timezone.utc)
        video_id = UUID("12345678-1234-5678-1234-567812345678")
        history = main.AnalysisHistory(
            id=7,
            user_id="installation-id",
            view_type="rear",
            metrics_json={},
            ai_report_text_zh="中文報告",
            ai_report_text_en="English report",
            analysis_video_id=video_id.hex,
            analysis_video_expires_at=now - timedelta(seconds=1),
            created_at=now - timedelta(hours=24, seconds=1),
        )

        with tempfile.TemporaryDirectory() as output_directory:
            video_path = Path(output_directory, f"{video_id.hex}.mp4")
            video_path.write_bytes(b"video")
            with (
                patch("main.ANALYSIS_VIDEO_DIR", Path(output_directory)),
                self.assertRaises(HTTPException) as raised,
            ):
                main.get_analysis_video(
                    video_id,
                    db=_HistoryDatabase([history]),
                )

            self.assertEqual(raised.exception.status_code, 410)
            self.assertFalse(video_path.exists())

    def test_endpoint_analyzes_the_selected_window_of_a_long_source(self):
        with tempfile.NamedTemporaryFile(delete=False, suffix=".mp4") as video:
            temp_path = Path(video.name)

        with tempfile.TemporaryDirectory() as output_directory:
            upload = UploadFile(filename="long-run.mp4", file=BytesIO(b"video"))
            database = _FakeDatabase()
            metrics = {
                "metrics": {
                    "步頻": {
                        "value": 170,
                        "warnings": [
                            "Fewer than three stance phases were available."
                        ],
                    }
                }
            }

            def write_visualization(_source, _view, _window, output_path):
                Path(output_path).write_bytes(b"visualized-video")

            with (
                patch(
                    "main._save_upload_to_tempfile",
                    new=AsyncMock(return_value=temp_path),
                ),
                patch("main._video_duration_seconds", return_value=45),
                patch("main.analyze_video", return_value=metrics) as analyze,
                patch(
                    "main.create_analysis_visualization_clip",
                    side_effect=write_visualization,
                ) as visualize,
                patch(
                    "main.generate_posture_report",
                    return_value={
                        "report_zh": "繁體中文報告",
                        "report_en": "English report",
                    },
                ) as generate_report,
                patch("main.ANALYSIS_VIDEO_DIR", Path(output_directory)),
            ):
                result = asyncio.run(
                    main.analyze_running_video(
                        view="side",
                        facing="left",
                        video=upload,
                        user_id="test-user",
                        trim_start_seconds=5,
                        trim_end_seconds=35,
                        db=database,
                    )
                )

                window = AnalysisWindow(start_seconds=5.0, end_seconds=35.0)
                analyze.assert_called_once_with(
                    temp_path,
                    "side",
                    window,
                    running_direction="right_to_left",
                )
                visualization_path = Path(visualize.call_args.args[3])
                self.assertEqual(
                    visualize.call_args.args[:3],
                    (temp_path, "side", window),
                )
                generate_report.assert_called_once_with(metrics)
                public_warning = result["metrics"]["metrics"]["步頻"]["warnings"][0]
                self.assertEqual(public_warning["code"], "limited_samples")
                self.assertEqual(
                    database.history.metrics_json,
                    result["metrics"],
                )
                self.assertEqual(result["direction"], "Side View — Left")
                self.assertEqual(result["view_type"], "side_left")
                self.assertEqual(database.history.view_type, "side_left")
                self.assertEqual(result["report_zh"], "繁體中文報告")
                self.assertEqual(result["report_en"], "English report")
                self.assertNotIn("report", result)
                self.assertEqual(database.history.ai_report_text_zh, "繁體中文報告")
                self.assertEqual(database.history.ai_report_text_en, "English report")
                self.assertEqual(result["analysis_video_status"], "available")
                self.assertEqual(
                    database.history.analysis_video_id,
                    result["analysis_video_url"].rsplit("/", 1)[-1].replace("-", ""),
                )
                self.assertEqual(
                    result["analysis_video_expires_at"],
                    database.history.analysis_video_expires_at.isoformat(),
                )
                self.assertEqual(
                    int(
                        (
                            database.history.analysis_video_expires_at
                            - database.history.created_at
                        ).total_seconds()
                    ),
                    86400,
                )
                self.assertEqual(
                    visualization_path.stat().st_mtime,
                    database.history.created_at.timestamp(),
                )
                video_id = UUID(result["analysis_video_url"].rsplit("/", 1)[-1])
                response = main.get_analysis_video(
                    video_id,
                    db=_HistoryDatabase([database.history]),
                )
                self.assertEqual(Path(response.path), visualization_path)
                self.assertEqual(response.media_type, "video/mp4")

    def test_analysis_completes_when_the_visualization_is_unavailable(self):
        with tempfile.NamedTemporaryFile(delete=False, suffix=".mp4") as video:
            temp_path = Path(video.name)

        with tempfile.TemporaryDirectory() as output_directory:
            upload = UploadFile(filename="run.mp4", file=BytesIO(b"video"))
            database = _FakeDatabase()

            with (
                patch(
                    "main._save_upload_to_tempfile",
                    new=AsyncMock(return_value=temp_path),
                ),
                patch("main._video_duration_seconds", return_value=20),
                patch("main.analyze_video", return_value={"cadence": 170}),
                patch(
                    "main.create_analysis_visualization_clip",
                    side_effect=RuntimeError("encoder failed"),
                ),
                patch(
                    "main.generate_posture_report",
                    return_value={"report_zh": "中文報告", "report_en": "English report"},
                ),
                patch("main.ANALYSIS_VIDEO_DIR", Path(output_directory)),
            ):
                result = asyncio.run(
                    main.analyze_running_video(
                        view="side",
                        facing="left",
                        video=upload,
                        user_id="installation-id",
                        trim_start_seconds=0,
                        trim_end_seconds=20,
                        db=database,
                    )
                )

        self.assertEqual(result["status"], "completed")
        self.assertEqual(result["analysis_video_status"], "unavailable")
        self.assertIsNone(result["analysis_video_url"])
        self.assertIsNone(database.history.analysis_video_id)
        self.assertEqual(database.history.ai_report_text_zh, "中文報告")
        self.assertEqual(database.history.ai_report_text_en, "English report")

    def test_indeterminate_auto_view_requests_manual_selection_without_history(self):
        with tempfile.NamedTemporaryFile(delete=False, suffix=".mp4") as video:
            temp_path = Path(video.name)

        upload = UploadFile(filename="uncertain-run.mp4", file=BytesIO(b"video"))
        database = _FakeDatabase()
        resolution = {
            "status": "indeterminate",
            "resolved_view": None,
            "direction": None,
            "confidence": 0.0,
            "algorithm_version": "public-demo-v1",
            "evidence": {"geometry": {"side_checks": {}}},
        }

        with (
            patch(
                "main._save_upload_to_tempfile",
                new=AsyncMock(return_value=temp_path),
            ),
            patch("main._video_duration_seconds", return_value=20),
            patch(
                "main.analyze_video_with_capture_view",
                return_value={
                    "status": "needs_view_selection",
                    "capture_view_resolution": resolution,
                },
            ) as resolve,
        ):
            result = asyncio.run(
                main.analyze_running_video(
                    view="auto",
                    video=upload,
                    user_id="test-user",
                    trim_start_seconds=0,
                    trim_end_seconds=20,
                    db=database,
                )
            )

        self.assertEqual(result["status"], "needs_view_selection")
        self.assertNotIn("capture_view_resolution", result)
        resolve.assert_called_once_with(
            temp_path,
            "auto",
            AnalysisWindow(start_seconds=0.0, end_seconds=20.0),
        )
        self.assertFalse(hasattr(database, "history"))
        self.assertEqual(database.capture_view_audit.status, "indeterminate")
        self.assertEqual(database.capture_view_audit.confidence, 0.0)
        self.assertEqual(
            database.capture_view_audit.evidence_json,
            resolution["evidence"],
        )

    def test_completed_auto_view_persists_the_resolved_direction_and_audit(self):
        with tempfile.NamedTemporaryFile(delete=False, suffix=".mp4") as video:
            temp_path = Path(video.name)

        with tempfile.TemporaryDirectory() as output_directory:
            upload = UploadFile(filename="side-run.mp4", file=BytesIO(b"video"))
            database = _FakeDatabase()
            metrics = {"cadence": 170}
            resolution = {
                "status": "resolved",
                "resolved_view": "side",
                "facing": "left",
                "direction": "Side View — Left",
                "confidence": 1.0,
                "algorithm_version": "public-demo-v1",
                "evidence": {"geometry": {"side_checks": {"hip_overlap": True}}},
            }

            def write_visualization(_source, _view, _window, output_path):
                Path(output_path).write_bytes(b"visualized-video")

            with (
                patch(
                    "main._save_upload_to_tempfile",
                    new=AsyncMock(return_value=temp_path),
                ),
                patch("main._video_duration_seconds", return_value=20),
                patch(
                    "main.analyze_video_with_capture_view",
                    return_value={
                        "status": "completed",
                        "view": "side",
                        "facing": "left",
                        "direction": "Side View — Left",
                        "metrics": metrics,
                        "capture_view_resolution": resolution,
                    },
                ),
                patch(
                    "main.create_analysis_visualization_clip",
                    side_effect=write_visualization,
                ) as visualize,
                patch(
                    "main.generate_posture_report",
                    return_value={"report_zh": "中文報告", "report_en": "English report"},
                ),
                patch("main.ANALYSIS_VIDEO_DIR", Path(output_directory)),
            ):
                result = asyncio.run(
                    main.analyze_running_video(
                        view="auto",
                        video=upload,
                        user_id="test-user",
                        trim_start_seconds=0,
                        trim_end_seconds=20,
                        db=database,
                    )
                )

            self.assertEqual(result["status"], "completed")
            self.assertEqual(result["view"], "side")
            self.assertEqual(result["direction"], "Side View — Left")
            self.assertEqual(database.history.view_type, "side_left")
            self.assertNotIn(
                "_capture_view_resolution",
                database.history.metrics_json,
            )
            self.assertEqual(database.capture_view_audit.status, "resolved")
            self.assertEqual(database.capture_view_audit.facing, "left")
            self.assertEqual(
                database.capture_view_audit.evidence_json,
                resolution["evidence"],
            )
            self.assertEqual(visualize.call_args.args[1], "side")


if __name__ == "__main__":
    unittest.main()
