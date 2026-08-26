from pathlib import Path

from fastapi import APIRouter, HTTPException, Request
from fastapi.responses import FileResponse, Response

from improvement_video_catalog import CLIP_FILES


def create_improvement_video_router(video_directory: Path) -> APIRouter:
    root = video_directory.resolve()
    router = APIRouter()

    @router.get("/api/improvement-videos/{clip_id}")
    def get_improvement_video(clip_id: str, request: Request) -> Response:
        relative_path = CLIP_FILES.get(clip_id)
        if relative_path is None:
            raise HTTPException(
                status_code=404,
                detail={"code": "improvement_video_not_found", "params": {}},
            )

        clip_path = root / relative_path
        if not clip_path.is_file():
            raise HTTPException(
                status_code=503,
                detail={"code": "improvement_video_unavailable", "params": {}},
            )

        response = FileResponse(
            path=clip_path,
            media_type="image/gif",
            headers={"Cache-Control": "public, max-age=86400"},
            stat_result=clip_path.stat(),
        )
        etag = response.headers["etag"]
        if request.headers.get("if-none-match") == etag:
            return Response(
                status_code=304,
                headers={
                    "Cache-Control": "public, max-age=86400",
                    "ETag": etag,
                },
            )
        return response

    return router
