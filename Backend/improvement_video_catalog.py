import json
from pathlib import Path


MANIFEST_PATH = Path(__file__).with_name("improvement_video_manifest.json")


def load_clip_files(manifest_path: Path = MANIFEST_PATH) -> dict[str, Path]:
    raw_manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    if not isinstance(raw_manifest, dict) or not raw_manifest:
        raise RuntimeError("Improvement video manifest must be a non-empty object")

    clip_files: dict[str, Path] = {}
    for clip_id, raw_path in raw_manifest.items():
        if not isinstance(clip_id, str) or not isinstance(raw_path, str):
            raise RuntimeError("Improvement video manifest entries must be strings")
        relative_path = Path(raw_path)
        if (
            relative_path.is_absolute()
            or ".." in relative_path.parts
            or relative_path.suffix.lower() != ".gif"
        ):
            raise RuntimeError(f"Unsafe improvement video path for {clip_id}")
        clip_files[clip_id] = relative_path
    return clip_files


CLIP_FILES = load_clip_files()
