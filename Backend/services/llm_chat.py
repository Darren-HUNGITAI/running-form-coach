"""Optional Running Form Coach chat service."""

import json
import os
import re
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


CHAT_SYSTEM_PROMPT = (
    "你是親切的 Running Form Coach 運動客服，請用繁體中文回答使用者的運動保健問題，"
    "對話要有溫度。"
)


def _post_chat_completion(
    messages: list[dict[str, Any]],
    *,
    timeout_seconds: float = 25,
) -> str:
    """送出 OpenAI 相容的 Chat Completions 請求並取回文字回覆。"""
    api_url = os.getenv("LLM_API_URL", "").strip()
    model = os.getenv("LLM_MODEL", "").strip()
    api_key = os.getenv("LLM_API_KEY", "").strip()
    missing = [
        name
        for name, value in (
            ("LLM_API_URL", api_url),
            ("LLM_MODEL", model),
            ("LLM_API_KEY", api_key),
        )
        if not value
    ]
    if missing:
        raise RuntimeError(
            "LLM service is disabled; missing environment variables: "
            + ", ".join(missing)
        )

    payload = {
        "model": model,
        "messages": messages,
        "temperature": 0.7,
    }
    request = Request(
        api_url,
        data=json.dumps(payload, ensure_ascii=False).encode("utf-8"),
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json; charset=utf-8",
            "Accept": "application/json",
        },
        method="POST",
    )

    try:
        # 分析流程的 LLM 僅負責產生文字回饋；不可因等待過久而卡住 App。
        with urlopen(request, timeout=timeout_seconds) as response:
            result = json.loads(response.read().decode("utf-8"))
    except HTTPError as error:
        detail = error.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"AI 服務請求失敗（HTTP {error.code}）：{detail}") from error
    except (URLError, TimeoutError) as error:
        reason = getattr(error, "reason", str(error))
        raise RuntimeError(f"無法連線至 AI 服務：{reason}") from error
    except json.JSONDecodeError as error:
        raise RuntimeError("AI 服務回傳非 JSON 格式資料。") from error

    try:
        content = result["choices"][0]["message"]["content"]
    except (KeyError, IndexError, TypeError) as error:
        raise RuntimeError(f"AI 服務回傳格式不符預期：{result}") from error

    if not isinstance(content, str) or not content.strip():
        raise RuntimeError("AI 服務未回傳有效文字內容。")
    return content.strip()


def _remove_thinking_text(content: str) -> str:
    """移除模型可能輸出的推理區塊，只保留對使用者的最終回答。"""
    cleaned = re.sub(r"<think>.*?</think>\s*", "", content, flags=re.IGNORECASE | re.DOTALL)
    cleaned = re.sub(r"<think\b[^>]*>.*$", "", cleaned, flags=re.IGNORECASE | re.DOTALL)
    cleaned = re.sub(r"<analysis>.*?</analysis>\s*", "", cleaned, flags=re.IGNORECASE | re.DOTALL)
    cleaned = re.sub(r"<analysis\b[^>]*>.*$", "", cleaned, flags=re.IGNORECASE | re.DOTALL)
    blocked_prefixes = ("思考", "推理", "分析過程", "reasoning", "thinking", "analysis")
    lines = [line for line in cleaned.splitlines() if not line.strip().lower().startswith(blocked_prefixes)]
    return "\n".join(lines).strip()


def _is_english(language: str) -> bool:
    return language.strip().lower().startswith("en")


def _chat_fallback(language: str) -> str:
    if _is_english(language):
        return "AI support is responding slowly. Please try again shortly, or ask about recording, uploads, and running-form reports in the app."
    return "AI 客服目前回覆較慢，請稍後再試。你也可以詢問本 APP 的錄影、上傳與跑姿報告使用方式。"


def _system_prompt_for(language: str) -> str:
    if _is_english(language):
        return (
            "You are friendly Running Form Coach support. Answer only app use, "
            "running-form education, and general exercise questions. Answer directly in English. "
            "Never output reasoning, thinking text, analysis tags, medical diagnoses, or injury predictions."
        )
    return (
        f"{CHAT_SYSTEM_PROMPT}\n"
        "請一律使用繁體中文直接回答，只回答本應用程式操作、跑姿教育與一般運動問題。"
        "禁止輸出思考過程、推理、分析步驟、標籤或醫療診斷。"
    )


def chat_with_ai(messages: list, language: str = "zh-TW") -> str:
    """以固定客服人設回應前端傳入的對話歷史。"""
    if not isinstance(messages, list):
        raise ValueError("messages 必須是陣列。")

    normalized_messages: list[dict[str, Any]] = [
        {
            "role": "system",
            "content": _system_prompt_for(language),
        }
    ]

    for message in messages:
        if not isinstance(message, dict):
            raise ValueError("messages 的每個項目必須是物件。")

        role = message.get("role")
        content = message.get("content")
        if role not in {"user", "assistant"} or not isinstance(content, str):
            raise ValueError("每則訊息需包含 role（user 或 assistant）與文字 content。")

        normalized_messages.append({"role": role, "content": content})

    try:
        reply = _post_chat_completion(normalized_messages)
    except RuntimeError:
        return _chat_fallback(language)
    return _remove_thinking_text(reply) or _chat_fallback(language)
