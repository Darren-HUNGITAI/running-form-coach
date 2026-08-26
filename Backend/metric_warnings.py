"""Convert internal metric diagnostics into stable bilingual API warnings."""

from __future__ import annotations

from copy import deepcopy
from typing import Any


_WARNING_COPY: dict[str, tuple[str, str]] = {
    "provisional_thresholds": (
        "目前使用非臨床合成示範門檻，請勿作為健康或訓練決策依據。",
        "Synthetic non-clinical demo thresholds are in use; do not rely on this assessment for health or training decisions.",
    ),
    "insufficient_capture_evidence": (
        "可用的姿態關鍵點不足，請確認全身清楚入鏡後重新錄製。",
        "Too few usable pose landmarks were available. Record again with the full body clearly visible.",
    ),
    "limited_samples": (
        "可用步態週期較少，請將本次數值視為初步參考。",
        "Few gait cycles were available, so treat this result as preliminary.",
    ),
    "tracking_uncertainty": (
        "部分身體關鍵點追蹤較不穩定，建議搭配分析影片確認。",
        "Some body landmarks were tracked less reliably; review the analysis video alongside this result.",
    ),
    "event_detection_uncertain": (
        "步態事件偵測證據不足，本項數值可能無法使用或需審慎解讀。",
        "Gait-event evidence was limited, so this value may be unavailable or require cautious interpretation.",
    ),
    "metric_quality_notice": (
        "本項量測的影片品質有限，請搭配信心值與分析影片解讀。",
        "Video quality limited this measurement; interpret it with its confidence value and analysis video.",
    ),
}


def _warning_code(raw_warning: str) -> str:
    warning = raw_warning.casefold()
    if "threshold" in warning and (
        "calibrat" in warning or "mvp" in warning or "synthetic" in warning
    ):
        return "provisional_thresholds"
    if any(
        fragment in warning
        for fragment in (
            "not enough valid landmark",
            "insufficient landmark",
            "no valid landmark",
            "valid frame ratio",
        )
    ):
        return "insufficient_capture_evidence"
    if any(
        fragment in warning
        for fragment in ("fewer than three", "too few stance", "limited sample")
    ):
        return "limited_samples"
    if any(
        fragment in warning
        for fragment in (
            "near-camera leg",
            "better-tracked leg",
            "physical-leg assignment",
            "required repair or filtering",
            "contact-sequence confidence",
        )
    ):
        return "tracking_uncertainty"
    if any(
        fragment in warning
        for fragment in (
            "fallback is disabled",
            "initial-contact frames were not detected",
            "no initial-contact-to-toe-off",
            "contacts was inferred",
            "contacts were inferred",
            "missing same-leg contacts",
        )
    ):
        return "event_detection_uncertain"
    return "metric_quality_notice"


def _localized_warning(raw_warning: str) -> dict[str, Any]:
    code = _warning_code(raw_warning)
    text_zh, text_en = _WARNING_COPY[code]
    return {
        "code": code,
        "text_zh": text_zh,
        "text_en": text_en,
        "params": {},
    }


def _walk(value: Any) -> Any:
    if isinstance(value, dict):
        localized = {}
        for key, child in value.items():
            if key == "warnings" and isinstance(child, list):
                localized[key] = [
                    deepcopy(warning)
                    if isinstance(warning, dict)
                    else _localized_warning(warning)
                    for warning in child
                    if isinstance(warning, (str, dict))
                ]
            else:
                localized[key] = _walk(child)
        return localized
    if isinstance(value, list):
        return [_walk(item) for item in value]
    return deepcopy(value)


def localize_metric_warnings(metrics: dict[str, Any]) -> dict[str, Any]:
    """Return an API-safe copy with every warning localized independently."""

    return _walk(metrics)
