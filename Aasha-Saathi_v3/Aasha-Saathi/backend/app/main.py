"""Serves the web app and a small proxy that keeps the Gnani key on the server."""
import logging
import time
from collections import deque
from pathlib import Path
from typing import Literal

from fastapi import Depends, FastAPI, File, Form, HTTPException, Request, UploadFile
from fastapi.responses import JSONResponse, Response
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

from .config import load_settings
from .gnani import GnaniClient, ProviderError

logging.basicConfig(level=logging.INFO, format='{"level":"%(levelname)s","msg":"%(message)s"}')
log = logging.getLogger("aasha")

MAX_AUDIO_BYTES = 1_500_000
RATE_LIMIT_PER_MINUTE = 40
Language = Literal["en-IN", "hi-IN", "te-IN"]
WEB_DIR = Path(__file__).resolve().parents[2] / "web"

app = FastAPI(title="Aasha Saathi", version="0.1.0")
_hits: dict[str, deque] = {}


def get_client() -> GnaniClient:
    return GnaniClient(load_settings())


def rate_limit(request: Request) -> None:
    """Basic protection of API credits if the demo is hosted publicly."""
    who = request.client.host if request.client else "unknown"
    now = time.monotonic()
    if len(_hits) > 1000:
        _hits.clear()
    queue = _hits.setdefault(who, deque())
    while queue and now - queue[0] > 60:
        queue.popleft()
    if len(queue) >= RATE_LIMIT_PER_MINUTE:
        raise HTTPException(429, "rate_limited")
    queue.append(now)


class TtsRequest(BaseModel):
    text: str = Field(min_length=1, max_length=500)
    language: Language


@app.exception_handler(ProviderError)
async def provider_error(_: Request, exc: ProviderError):
    log.info("voice provider unavailable: %s", exc.code)
    return JSONResponse({"error": exc.code}, status_code=exc.status)


@app.middleware("http")
async def headers(request: Request, call_next):
    response = await call_next(request)
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["Referrer-Policy"] = "no-referrer"
    if request.url.path not in ("/docs", "/redoc"):
        response.headers["Content-Security-Policy"] = (
            "default-src 'self'; media-src 'self' blob:; img-src 'self' data:; "
            "connect-src 'self'; object-src 'none'; base-uri 'none'")
    response.headers["Cache-Control"] = "no-cache"
    return response


@app.get("/api/health")
def health():
    return {"status": "ok"}


@app.get("/api/config")
def config(client: GnaniClient = Depends(get_client)):
    return {"gnani_configured": bool(client.settings.api_key), "demo_mode": True}


@app.post("/api/stt", dependencies=[Depends(rate_limit)])
async def stt(audio: UploadFile = File(...), language: Language = Form(...),
              client: GnaniClient = Depends(get_client)):
    data = await audio.read(MAX_AUDIO_BYTES + 1)
    if len(data) > MAX_AUDIO_BYTES:
        raise HTTPException(413, "audio_too_large")
    if not data.startswith(b"RIFF"):
        raise HTTPException(415, "wav_required")
    return await client.transcribe(data, language)


@app.post("/api/tts", dependencies=[Depends(rate_limit)])
async def tts(body: TtsRequest, client: GnaniClient = Depends(get_client)):
    return Response(await client.synthesize(body.text, body.language), media_type="audio/wav")


# Mounted last so /api routes win. This is what port 3000 shows.
app.mount("/", StaticFiles(directory=WEB_DIR, html=True), name="web")
