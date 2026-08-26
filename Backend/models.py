"""跑姿分析系統的 SQLAlchemy ORM 模型。"""

from datetime import datetime, timezone

from sqlalchemy import JSON, Column, DateTime, Float, Integer, String, Text

from database import Base


class AnalysisHistory(Base):
    """儲存使用者每一次跑姿分析結果與 AI 報告。"""

    __tablename__ = "analysis_history"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    user_id = Column(String(100), nullable=False, index=True)
    view_type = Column(String(20), nullable=False)
    metrics_json = Column(JSON, nullable=False)
    ai_report_text_zh = Column(Text, nullable=False)
    ai_report_text_en = Column(Text, nullable=False)
    report_source = Column(String(16), nullable=False, default="fallback")
    report_fallback_reason = Column(String(80), nullable=True)
    analysis_video_id = Column(
        String(32),
        nullable=True,
        unique=True,
        index=True,
    )
    analysis_video_expires_at = Column(
        DateTime(timezone=True),
        nullable=True,
        index=True,
    )
    created_at = Column(
        DateTime(timezone=True),
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
        index=True,
    )


class CaptureViewResolutionAudit(Base):
    """Internal evidence retained for every automatic capture-view outcome."""

    __tablename__ = "capture_view_resolution_audit"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    user_id = Column(String(100), nullable=False, index=True)
    status = Column(String(20), nullable=False, index=True)
    resolved_view = Column(String(20), nullable=True)
    facing = Column(String(10), nullable=True)
    direction = Column(String(50), nullable=True)
    confidence = Column(Float, nullable=False)
    algorithm_version = Column(String(100), nullable=False)
    evidence_json = Column(JSON, nullable=False)
    created_at = Column(
        DateTime(timezone=True),
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
        index=True,
    )
