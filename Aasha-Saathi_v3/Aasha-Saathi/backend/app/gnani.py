"""Gnani (Vachana) REST client.

Request shapes follow https://docs.gnani.ai/api/introduction/quick-start and
https://docs.gnani.ai/api/TTS/tts-inference (read 29 Nov 2026).
"""
import httpx

from .config import Settings


class ProviderError(Exception):
    def __init__(self, code: str, status: int = 502):
        super().__init__(code)
        self.code = code
        self.status = status


class GnaniClient:
    def __init__(self, settings: Settings, transport: httpx.AsyncBaseTransport | None = None):
        self.settings = settings
        self.transport = transport

    async def _post(self, path: str, **kwargs) -> httpx.Response:
        if not self.settings.api_key:
            raise ProviderError("key_not_set", 503)
        try:
            async with httpx.AsyncClient(
                base_url=self.settings.base_url, timeout=self.settings.timeout, transport=self.transport
            ) as client:
                response = await client.post(path, headers={"X-API-Key-ID": self.settings.api_key}, **kwargs)
        except httpx.TimeoutException as exc:
            raise ProviderError("provider_timeout", 504) from exc
        except httpx.HTTPError as exc:
            raise ProviderError("provider_unreachable") from exc
        if response.status_code != 200:
            # The provider's body is not forwarded, so nothing sensitive can leak.
            raise ProviderError(f"provider_http_{response.status_code}")
        return response

    async def transcribe(self, audio: bytes, language: str) -> dict:
        response = await self._post(
            "/stt/v3",
            files={"audio_file": ("speech.wav", audio, "audio/wav")},
            # indic-auto handles mixed-language speech; the model is v3.0 only.
            data={
                "model": self.settings.stt_model,
                "language_code": "indic-auto" if self.settings.stt_model == "prisma-v3.0" else language,
            },
        )
        try:
            body = response.json()
            transcript = body["transcript"]
        except (ValueError, KeyError, TypeError) as exc:
            raise ProviderError("provider_bad_response") from exc
        if body.get("success") is False or not isinstance(transcript, str):
            raise ProviderError("provider_bad_response")
        # The documented response has no confidence score, so none is invented.
        return {"transcript": transcript, "confidence": None,
                "detected_language": body.get("detected_language_code")}

    async def synthesize(self, text: str, language: str) -> bytes:
        response = await self._post(
            "/api/v1/tts/inference",
            json={
                "text": text,
                "voice": self.settings.tts_voice,
                "model": self.settings.tts_model,
                "language": language,
                "speed": 0.9,
                "audio_config": {"sample_rate": 22050, "num_channels": 1, "sample_width": 2,
                                 "encoding": "linear_pcm", "container": "wav"},
            },
        )
        if not response.content.startswith(b"RIFF"):
            raise ProviderError("provider_bad_response")
        return response.content
