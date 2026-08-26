"""Running Form Coach FastAPI entry point."""

from __future__ import annotations
import asyncio
from contextlib import asynccontextmanager, suppress
from dotenv import load_dotenv
load_dotenv()
import os
import logging
import tempfile
import time
from datetime import datetime, timedelta, timezone
from enum import Enum
from pathlib import Path
from typing import Any, Literal, TypedDict
from uuid import UUID, uuid4

import cv2
from fastapi import Depends, FastAPI, File, Form, HTTPException, UploadFile
from fastapi.concurrency import run_in_threadpool
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse
from starlette.requests import Request
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from database import Base, engine, get_db
from models import AnalysisHistory, CaptureViewResolutionAudit
from analysis_visualization import create_analysis_visualization_clip
from improvement_videos import create_improvement_video_router
from pose_video_gate import (
    PoseModelUnavailableError,
    analyze_video,
    analyze_video_with_capture_view,
    normalize_view,
    resolve_manual_capture_view,
)
from services.llm_chat import chat_with_ai
from services.llm_report import generate_posture_report
from metric_warnings import localize_metric_warnings
from posterior_view_trends import build_posterior_view_trend_summary
from side_view_presentation import (
    is_legacy_side_view_metrics,
    project_side_view_metrics_for_presentation,
    redact_suppressed_metric_report,
)
from side_view_trends import build_side_view_trend_summary
from video_trim import validate_analysis_window

logger = logging.getLogger(__name__)


def _positive_int_env(name: str, default: int) -> int:
    raw_value = os.getenv(name, str(default)).strip()
    try:
        value = int(raw_value)
    except ValueError as error:
        raise RuntimeError(f"{name} must be a positive integer") from error
    if value <= 0:
        raise RuntimeError(f"{name} must be a positive integer")
    return value


DEFAULT_CORS_ORIGINS = (
    "http://localhost:3000",
    "http://localhost:5173",
    "http://localhost:8080",
    "http://127.0.0.1:3000",
    "http://127.0.0.1:5173",
    "http://127.0.0.1:8080",
)


def _configured_cors_origins() -> list[str]:
    raw_value = os.getenv("CORS_ORIGINS", "")
    origins = [item.strip().rstrip("/") for item in raw_value.split(",") if item.strip()]
    if not origins:
        origins = list(DEFAULT_CORS_ORIGINS)
    if any("*" in origin for origin in origins):
        raise RuntimeError("CORS_ORIGINS must list explicit origins; '*' is not allowed")
    return list(dict.fromkeys(origins))


CORS_ORIGINS = _configured_cors_origins()
MAX_UPLOAD_BYTES = _positive_int_env("MAX_UPLOAD_BYTES", 100 * 1024 * 1024)
ANALYSIS_VIDEO_DIR = Path(
    os.getenv(
        "ANALYSIS_VIDEO_DIR",
        Path(__file__).resolve().parent.parent / "runtime" / "analysis-videos",
    )
).resolve()
IMPROVEMENT_VIDEO_DIR = Path(
    os.getenv(
        "IMPROVEMENT_VIDEO_DIR",
        Path(__file__).resolve().parent / "assets" / "improvement_videos",
    )
).resolve()
ANALYSIS_VIDEO_RETENTION = timedelta(hours=24)
ANALYSIS_VIDEO_CLEANUP_INTERVAL_SECONDS = max(
    60,
    int(os.getenv("ANALYSIS_VIDEO_CLEANUP_INTERVAL_SECONDS", "900")),
)


class AnalysisVideoAvailability(str, Enum):
    AVAILABLE = "available"
    EXPIRED = "expired"
    UNAVAILABLE = "unavailable"


class AnalysisVideoMetadata(TypedDict):
    analysis_video_status: str
    analysis_video_url: str | None
    analysis_video_expires_at: str | None


def _api_exception(
    status_code: int,
    code: str,
    params: dict[str, Any] | None = None,
) -> HTTPException:
    return HTTPException(
        status_code=status_code,
        detail={"code": code, "params": params or {}},
    )


async def _analysis_video_cleanup_loop() -> None:
    while True:
        await asyncio.sleep(ANALYSIS_VIDEO_CLEANUP_INTERVAL_SECONDS)
        await run_in_threadpool(_delete_expired_analysis_videos)


@asynccontextmanager
async def _app_lifespan(_app: FastAPI):
    Base.metadata.create_all(bind=engine)
    ANALYSIS_VIDEO_DIR.mkdir(parents=True, exist_ok=True)
    _delete_expired_analysis_videos()
    cleanup_task = asyncio.create_task(_analysis_video_cleanup_loop())
    try:
        yield
    finally:
        cleanup_task.cancel()
        with suppress(asyncio.CancelledError):
            await cleanup_task


app = FastAPI(
    title="Running Form Coach API",
    version="public-demo-v1",
    description="跑姿教育分析與選用的 AI 文字回饋服務。",
    lifespan=_app_lifespan,
)
app.include_router(create_improvement_video_router(IMPROVEMENT_VIDEO_DIR))


@app.exception_handler(RequestValidationError)
async def request_validation_exception_handler(
    _request: Request | None,
    _error: RequestValidationError,
) -> JSONResponse:
    return JSONResponse(
        status_code=422,
        content={"code": "request_validation_failed", "params": {}},
    )

app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_credentials=False,
    allow_methods=["GET", "POST"],
    allow_headers=["Authorization", "Content-Type"],
)


class ChatRequest(BaseModel):
    """前端送入的客服對話歷史。"""

    messages: list[dict[str, Any]] = Field(..., min_length=1)
    language: str = "zh-TW"


async def _save_upload_to_tempfile(video: UploadFile) -> Path:
    """串流儲存上傳影片，避免一次將整部影片讀入記憶體。"""
    suffix = Path(video.filename or "upload.mp4").suffix.lower()
    if not suffix or len(suffix) > 10:
        suffix = ".mp4"

    temp_file = tempfile.NamedTemporaryFile(delete=False, suffix=suffix)
    temp_path = Path(temp_file.name)
    uploaded_bytes = 0
    try:
        with temp_file:
            while chunk := await video.read(1024 * 1024):
                uploaded_bytes += len(chunk)
                if uploaded_bytes > MAX_UPLOAD_BYTES:
                    raise _api_exception(
                        413,
                        "analysis_video_too_large",
                        {"max_bytes": MAX_UPLOAD_BYTES},
                    )
                temp_file.write(chunk)
    except Exception:
        temp_path.unlink(missing_ok=True)
        raise
    finally:
        await video.close()

    return temp_path


def _video_duration_seconds(video_path: Path) -> float:
    """從影片 metadata 取得時長，作為伺服器端的最終輸入驗證。"""
    capture = cv2.VideoCapture(str(video_path))
    try:
        if not capture.isOpened():
            raise ValueError("無法讀取上傳影片。")
        fps = float(capture.get(cv2.CAP_PROP_FPS))
        frame_count = float(capture.get(cv2.CAP_PROP_FRAME_COUNT))
    finally:
        capture.release()

    if fps <= 0 or frame_count <= 0:
        raise ValueError("無法取得影片時長，請改用標準 MP4/MOV 影片重新上傳。")
    return frame_count / fps


def _history_to_dict(history: AnalysisHistory) -> dict[str, Any]:
    stored_metrics = history.metrics_json
    metrics = project_side_view_metrics_for_presentation(stored_metrics)
    remove_legacy_summary = is_legacy_side_view_metrics(stored_metrics)
    return {
        "id": history.id,
        "user_id": history.user_id,
        "view_type": history.view_type,
        "metrics": localize_metric_warnings(metrics),
        "report_zh": redact_suppressed_metric_report(
            history.ai_report_text_zh,
            remove_legacy_summary=remove_legacy_summary,
        ),
        "report_en": redact_suppressed_metric_report(
            history.ai_report_text_en,
            remove_legacy_summary=remove_legacy_summary,
        ),
        "report_source": history.report_source,
        "report_fallback_reason": history.report_fallback_reason,
        "created_at": history.created_at.isoformat() if history.created_at else None,
        **_analysis_video_metadata(history),
    }


def _utc_datetime(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc)


def _analysis_video_metadata(history: AnalysisHistory) -> AnalysisVideoMetadata:
    expires_at = history.analysis_video_expires_at
    expires_at_utc = _utc_datetime(expires_at) if expires_at is not None else None
    metadata: AnalysisVideoMetadata = {
        "analysis_video_status": AnalysisVideoAvailability.UNAVAILABLE.value,
        "analysis_video_url": None,
        "analysis_video_expires_at": (
            expires_at_utc.isoformat() if expires_at_utc is not None else None
        ),
    }
    if not history.analysis_video_id or expires_at_utc is None:
        return metadata
    if datetime.now(timezone.utc) >= expires_at_utc:
        metadata["analysis_video_status"] = AnalysisVideoAvailability.EXPIRED.value
        return metadata
    try:
        video_id = UUID(history.analysis_video_id)
    except (TypeError, ValueError, AttributeError):
        return metadata
    if not _analysis_video_path(video_id).is_file():
        return metadata
    metadata["analysis_video_status"] = AnalysisVideoAvailability.AVAILABLE.value
    metadata["analysis_video_url"] = f"/api/analysis-videos/{video_id}"
    return metadata


def _history_view_type(view: str, facing: str | None) -> str:
    if view == "rear":
        return "rear"
    try:
        return {"left": "side_left", "right": "side_right"}[facing]
    except KeyError as error:
        raise ValueError("A concrete side view requires canonical facing.") from error


def _persist_capture_view_resolution(
    db: Session,
    *,
    user_id: str,
    resolution: dict[str, Any],
) -> None:
    audit = CaptureViewResolutionAudit(
        user_id=user_id,
        status=str(resolution["status"]),
        resolved_view=resolution.get("resolved_view"),
        facing=resolution.get("facing"),
        direction=resolution.get("direction"),
        confidence=float(resolution["confidence"]),
        algorithm_version=str(resolution["algorithm_version"]),
        evidence_json=resolution.get("evidence", {}),
    )
    db.add(audit)
    db.commit()


def _delete_expired_analysis_videos() -> None:
    if not ANALYSIS_VIDEO_DIR.is_dir():
        return

    cutoff = time.time() - ANALYSIS_VIDEO_RETENTION.total_seconds()
    for candidate in ANALYSIS_VIDEO_DIR.glob("*.mp4"):
        try:
            if candidate.stat().st_mtime < cutoff:
                candidate.unlink()
        except FileNotFoundError:
            continue


def _analysis_video_path(video_id: UUID) -> Path:
    return ANALYSIS_VIDEO_DIR / f"{video_id.hex}.mp4"


def _allocate_analysis_video_path(video_id: UUID) -> Path:
    ANALYSIS_VIDEO_DIR.mkdir(parents=True, exist_ok=True)
    _delete_expired_analysis_videos()
    return _analysis_video_path(video_id)


def _mark_analysis_video_completed(video_path: Path, completed_at: datetime) -> None:
    completed_timestamp = _utc_datetime(completed_at).timestamp()
    os.utime(video_path, (completed_timestamp, completed_timestamp))


@app.get("/api/analysis-videos/{video_id}")
def get_analysis_video(
    video_id: UUID,
    db: Session = Depends(get_db),
) -> FileResponse:
    """串流回傳本次分析所產生的姿勢骨架影片。"""
    _delete_expired_analysis_videos()
    history = (
        db.query(AnalysisHistory)
        .filter(AnalysisHistory.analysis_video_id == video_id.hex)
        .first()
    )
    if history is None or history.analysis_video_expires_at is None:
        raise _api_exception(404, "analysis_video_not_found")
    video_path = _analysis_video_path(video_id)
    if datetime.now(timezone.utc) >= _utc_datetime(
        history.analysis_video_expires_at
    ):
        video_path.unlink(missing_ok=True)
        raise _api_exception(410, "analysis_video_expired")
    if not video_path.is_file():
        raise _api_exception(404, "analysis_video_unavailable")
    return FileResponse(
        path=video_path,
        media_type="video/mp4",
        headers={"Cache-Control": "private, no-store"},
    )


@app.post("/api/analyze")
async def analyze_running_video(
    view: str = Form(...),
    video: UploadFile = File(...),
    user_id: str = Form(...),
    trim_start_seconds: float = Form(0.0),
    trim_end_seconds: float | None = Form(None),
    facing: str | None = Form(None),
    db: Session = Depends(get_db),
) -> dict[str, Any]:
    """分析使用者完整選取片段（最多 30 秒），產生報告並寫入歷史資料。"""
    if not user_id.strip():
        raise _api_exception(422, "analysis_user_id_required")
    if not video.filename:
        raise _api_exception(422, "analysis_video_required")

    try:
        normalized_view = normalize_view(view)
    except ValueError as error:
        raise _api_exception(422, "analysis_invalid_view", {"view": view}) from error
    manual_capture_view = None
    if normalized_view != "auto":
        try:
            manual_capture_view = resolve_manual_capture_view(
                normalized_view,
                facing if isinstance(facing, str) else None,
            )
        except ValueError as error:
            raise _api_exception(
                422,
                "analysis_invalid_facing",
                {
                    "view": normalized_view,
                    "facing": facing if isinstance(facing, str) else None,
                },
            ) from error

    temp_path: Path | None = None
    analysis_video_path: Path | None = None
    analysis_video_published = False
    try:
        temp_path = await _save_upload_to_tempfile(video)
        duration_seconds = await run_in_threadpool(_video_duration_seconds, temp_path)
        window = validate_analysis_window(
            source_duration_seconds=duration_seconds,
            trim_start_seconds=trim_start_seconds,
            trim_end_seconds=trim_end_seconds,
        )
        if normalized_view == "auto":
            analysis = await run_in_threadpool(
                analyze_video_with_capture_view,
                temp_path,
                normalized_view,
                window,
            )
            capture_view_resolution = analysis["capture_view_resolution"]
            _persist_capture_view_resolution(
                db,
                user_id=user_id.strip(),
                resolution=capture_view_resolution,
            )
            if analysis["status"] == "needs_view_selection":
                return {"status": "needs_view_selection"}
            resolved_view = analysis["view"]
            resolved_facing = analysis["facing"]
            direction = analysis["direction"]
            metrics = analysis["metrics"]
        else:
            assert manual_capture_view is not None
            resolved_view = manual_capture_view["view"]
            resolved_facing = manual_capture_view["facing"]
            direction = manual_capture_view["direction"]
            metrics = await run_in_threadpool(
                analyze_video,
                temp_path,
                resolved_view,
                window,
                running_direction=manual_capture_view["running_direction"],
            )
        analysis_video_id: UUID | None = uuid4()
        analysis_video_path = _allocate_analysis_video_path(analysis_video_id)
        try:
            await run_in_threadpool(
                create_analysis_visualization_clip,
                temp_path,
                resolved_view,
                window,
                analysis_video_path,
            )
        except Exception:
            logger.exception("Analysis visualization clip is unavailable")
            analysis_video_path.unlink(missing_ok=True)
            analysis_video_id = None
        presentation_metrics = project_side_view_metrics_for_presentation(metrics)
        reports = await run_in_threadpool(
            generate_posture_report,
            presentation_metrics,
        )
        stored_metrics = localize_metric_warnings(metrics)
        public_metrics = localize_metric_warnings(presentation_metrics)
        completed_at = datetime.now(timezone.utc)
        if analysis_video_id is not None and analysis_video_path is not None:
            try:
                _mark_analysis_video_completed(analysis_video_path, completed_at)
            except OSError:
                logger.exception("Analysis visualization retention timestamp failed")
                analysis_video_path.unlink(missing_ok=True)
                analysis_video_id = None
        analysis_video_expires_at = (
            completed_at + ANALYSIS_VIDEO_RETENTION
            if analysis_video_id is not None
            else None
        )

        history = AnalysisHistory(
            user_id=user_id.strip(),
            view_type=_history_view_type(resolved_view, resolved_facing),
            metrics_json=public_metrics,
            ai_report_text_zh=reports["report_zh"],
            ai_report_text_en=reports["report_en"],
            report_source=reports.get("report_source", "fallback"),
            report_fallback_reason=reports.get("report_fallback_reason"),
            analysis_video_id=(
                analysis_video_id.hex if analysis_video_id is not None else None
            ),
            analysis_video_expires_at=analysis_video_expires_at,
            created_at=completed_at,
        )
        db.add(history)
        db.commit()
        db.refresh(history)

        analysis_video_published = analysis_video_id is not None
        return {
            "status": "completed",
            "id": history.id,
            "view": resolved_view,
            "view_type": history.view_type,
            "direction": direction,
            "metrics": public_metrics,
            "report_zh": reports["report_zh"],
            "report_en": reports["report_en"],
            "report_source": reports.get("report_source", "fallback"),
            "report_fallback_reason": reports.get("report_fallback_reason"),
            **_analysis_video_metadata(history),
            "created_at": history.created_at.isoformat(),
        }
    except HTTPException:
        raise
    except PoseModelUnavailableError as error:
        raise _api_exception(503, "analysis_model_unavailable") from error
    except (ValueError, FileNotFoundError) as error:
        raise _api_exception(422, "analysis_invalid_input") from error
    except RuntimeError as error:
        # LLM 服務的連線、金鑰或回應格式錯誤。
        raise _api_exception(502, "analysis_service_unavailable") from error
    except Exception as error:
        db.rollback()
        logger.exception("跑姿分析失敗")
        raise _api_exception(500, "analysis_failed") from error
    finally:
        if temp_path is not None:
            temp_path.unlink(missing_ok=True)
        if analysis_video_path is not None and not analysis_video_published:
            analysis_video_path.unlink(missing_ok=True)


@app.post("/api/chat")
async def chat(request: ChatRequest) -> dict[str, str]:
    """轉送使用者對話歷史至選用的 Running Form Coach LLM。"""
    try:
        reply = await run_in_threadpool(chat_with_ai, request.messages, request.language)
    except (ValueError, RuntimeError) as error:
        raise _api_exception(502, "chat_service_unavailable") from error

    return {"reply": reply}


@app.get("/api/history/{user_id}")
def get_history(user_id: str, db: Session = Depends(get_db)) -> dict[str, list[dict[str, Any]]]:
    """取得指定使用者的所有跑姿分析歷史（由新至舊）。"""
    try:
        histories = (
            db.query(AnalysisHistory)
            .filter(AnalysisHistory.user_id == user_id)
            .order_by(AnalysisHistory.created_at.desc())
            .all()
        )
        return {"items": [_history_to_dict(history) for history in histories]}
    except HTTPException:
        raise
    except Exception as error:
        logger.exception("Failed to load analysis history")
        raise _api_exception(500, "history_failed") from error


@app.get("/api/trends/side/{user_id}")
def get_side_view_trends(
    user_id: str,
    facing: Literal["left", "right"],
    db: Session = Depends(get_db),
) -> dict[str, Any]:
    """Return backend-filtered points and mean assessments for one side."""
    try:
        histories = (
            db.query(AnalysisHistory)
            .filter(
                AnalysisHistory.user_id == user_id,
                AnalysisHistory.view_type == f"side_{facing}",
            )
            .order_by(AnalysisHistory.created_at.asc())
            .all()
        )
        return build_side_view_trend_summary(
            histories,
            user_id=user_id,
            facing=facing,
        )
    except HTTPException:
        raise
    except Exception as error:
        logger.exception("Failed to load side-view trends")
        raise _api_exception(500, "trends_failed") from error


@app.get("/api/trends/rear/{user_id}")
def get_posterior_view_trends(
    user_id: str,
    db: Session = Depends(get_db),
) -> dict[str, Any]:
    """Return backend-filtered points and mean assessments for rear view."""
    try:
        histories = (
            db.query(AnalysisHistory)
            .filter(
                AnalysisHistory.user_id == user_id,
                AnalysisHistory.view_type == "rear",
            )
            .order_by(AnalysisHistory.created_at.asc())
            .all()
        )
        return build_posterior_view_trend_summary(histories, user_id=user_id)
    except HTTPException:
        raise
    except Exception as error:
        logger.exception("Failed to load posterior-view trends")
        raise _api_exception(500, "trends_failed") from error


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(
        "main:app",
        host=os.getenv("HOST", "127.0.0.1"),
        port=int(os.getenv("PORT", "8000")),
    )
