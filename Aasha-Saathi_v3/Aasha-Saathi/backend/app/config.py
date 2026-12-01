"""Settings come only from environment variables. Every one is optional."""
import os
from dataclasses import dataclass


@dataclass(frozen=True)
class Settings:
    api_key: str
    base_url: str
    timeout: float
    stt_model: str
    tts_model: str
    tts_voice: str


def load_settings() -> Settings:
    key = os.getenv("GNANI_API_KEY", "").strip()
    if key.lower().startswith("your_"):
        key = ""  # an unchanged placeholder from .env.example
    try:
        timeout = float(os.getenv("GNANI_TIMEOUT_SECONDS") or 3)
    except ValueError:
        timeout = 3.0
    return Settings(
        api_key=key,
        base_url=(os.getenv("GNANI_BASE_URL") or "https://api.vachana.ai").rstrip("/"),
        timeout=min(max(timeout, 0.5), 3.0),
        stt_model=os.getenv("GNANI_STT_MODEL") or "prisma-v3.0",
        tts_model=os.getenv("GNANI_TTS_MODEL") or "timbre-v3.0",
        tts_voice=os.getenv("GNANI_TTS_VOICE") or "Lakshmi",
    )
