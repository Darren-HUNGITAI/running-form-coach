"""SQLAlchemy and MySQL connection settings."""

import os
from urllib.parse import quote_plus

from sqlalchemy import create_engine
from sqlalchemy.orm import declarative_base, sessionmaker


# Local-only defaults keep a fresh checkout disconnected from remote infrastructure.
DB_HOST = os.getenv("DB_HOST", "127.0.0.1")
DB_USER = os.getenv("DB_USER")
DB_PASSWORD = os.getenv("DB_PASSWORD")
DB_NAME = os.getenv("DB_NAME", "running_form_coach")


def _database_url() -> str:
    """組合 MySQL 連線字串，且安全處理帳密中的特殊字元。"""
    if not all((DB_USER, DB_PASSWORD, DB_NAME)):
        raise RuntimeError(
            "資料庫環境變數未完整設定，請設定 DB_USER、DB_PASSWORD、DB_NAME。"
        )

    return (
        f"mysql+pymysql://{quote_plus(DB_USER)}:{quote_plus(DB_PASSWORD)}"
        f"@{DB_HOST}/{DB_NAME}?charset=utf8mb4"
    )


# ``pool_pre_ping`` avoids reusing stale MySQL connections.
engine = create_engine(
    _database_url(),
    pool_pre_ping=True,
    pool_recycle=1800,
    pool_size=5,
    max_overflow=10,
)

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()


def get_db():
    """提供 FastAPI 路由使用的資料庫 Session。"""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
