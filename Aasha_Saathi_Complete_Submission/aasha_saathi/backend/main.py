"""Thin proxy: keeps LLM keys off the device. The Flutter app works fully without it (Demo Mode)."""
import os
import time
from collections import defaultdict
from typing import Literal

import httpx
from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

SYSTEM_PROMPT = (
    "You are Aasha Saathi, a caring companion for elderly Indians. Reply ONLY with JSON: "
    '{"intent":str,"language":"te|hi|en","entities":{},"action":"none|confirm_medicine_taken|'
    "get_missed_medicines|check_suspicious_message|create_mood_event|retrieve_spiritual_content|"
    'create_daily_summary|get_medicine_schedule","requires_confirmation":bool,"response":str}. '
    "Reply in the elder's language. Never give medical diagnosis or dosage advice. "
    "Never place calls or send messages."
)  # Server-side prompt: client-supplied system prompts are ignored.

app = FastAPI(title="Aasha Saathi proxy")
origins = [o.strip() for o in os.getenv("ALLOWED_ORIGINS", "http://localhost:3000").split(",") if o.strip()]
app.add_middleware(CORSMiddleware, allow_origins=origins, allow_methods=["POST", "GET"], allow_headers=["Content-Type"])

_hits: dict[str, list[float]] = defaultdict(list)
RATE_LIMIT, WINDOW = int(os.getenv("RATE_LIMIT_PER_MIN", "20")), 60.0


class Msg(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(max_length=2000)


class ChatReq(BaseModel):
    system: str | None = None  # accepted for compatibility, ignored
    messages: list[Msg] = Field(min_length=1, max_length=12)


def _limit(ip: str) -> None:
    now = time.time()
    _hits[ip] = [t for t in _hits[ip] if now - t < WINDOW]
    if len(_hits[ip]) >= RATE_LIMIT:
        raise HTTPException(429, "rate_limited")
    _hits[ip].append(now)


@app.get("/health")
def health():
    return {"ok": True, "llm_configured": bool(os.getenv("ANTHROPIC_API_KEY"))}


@app.post("/chat")
async def chat(req: ChatReq, request: Request):
    _limit(request.client.host if request.client else "unknown")
    key = os.getenv("ANTHROPIC_API_KEY")
    if not key:
        raise HTTPException(503, "llm_not_configured")  # app falls back to deterministic engine
    if req.messages[-1].role != "user":
        raise HTTPException(422, "last_message_must_be_user")
    body = {
        "model": os.getenv("LLM_MODEL", "claude-sonnet-5-5"),
        "max_tokens": 500,
        "system": SYSTEM_PROMPT,
        "messages": [m.model_dump() for m in req.messages],
    }
    try:
        async with httpx.AsyncClient(timeout=15) as c:
            r = await c.post(
                "https://api.anthropic.com/v1/messages",
                headers={"x-api-key": key, "anthropic-version": "2023-06-01", "content-type": "application/json"},
                json=body,
            )
        r.raise_for_status()
        blocks = r.json().get("content", [])
        return {"text": "".join(b.get("text", "") for b in blocks if b.get("type") == "text")}
    except httpx.HTTPError:
        raise HTTPException(502, "llm_upstream_error")


@app.post("/stt")
def stt_gnani():
    # Not implemented: needs Gnani's official API docs and credentials. See docs/API_INTEGRATION.md.
    raise HTTPException(501, "gnani_not_implemented")
