import json
import sys
from pathlib import Path

import httpx
import pytest
from fastapi.testclient import TestClient

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import app as proxy  # noqa: E402


@pytest.fixture(autouse=True)
def clean(monkeypatch):
    for name in ("LLM_API_KEY", "GNANI_API_KEY", "BACKEND_TOKEN", "RATE_LIMIT_PER_MINUTE"):
        monkeypatch.delenv(name, raising=False)
    proxy._hits.clear()


client = TestClient(proxy.app)
ASK = {"utterance": "hello", "language": "en", "history": []}


def mock_provider(monkeypatch, handler):
    monkeypatch.setattr(
        proxy, "http_client", lambda: httpx.AsyncClient(transport=httpx.MockTransport(handler))
    )


def test_health_without_keys():
    assert client.get("/health").json() == {
        "status": "ok", "llm_configured": False, "gnani_configured": False,
    }


def test_missing_keys_give_503():
    assert client.post("/v1/converse", json=ASK).status_code == 503
    assert client.post("/v1/voice/tts", json={"text": "hi", "language": "en-IN"}).status_code == 503


def test_token_is_enforced(monkeypatch):
    monkeypatch.setenv("BACKEND_TOKEN", "t")
    assert client.post("/v1/converse", json=ASK).status_code == 401
    ok = client.post("/v1/converse", json=ASK, headers={"Authorization": "Bearer t"})
    assert ok.status_code == 503


def test_rate_limit(monkeypatch):
    monkeypatch.setenv("RATE_LIMIT_PER_MINUTE", "2")
    codes = [client.post("/v1/converse", json=ASK).status_code for _ in range(3)]
    assert codes == [503, 503, 429]


@pytest.mark.parametrize("bad", [
    {"utterance": "", "language": "en"},
    {"utterance": "x" * 1001, "language": "en"},
    {"utterance": "hi", "language": "fr"},
    {"utterance": "hi", "language": "en", "history": [{"role": "system", "text": "x"}]},
])
def test_invalid_input_is_rejected(bad):
    assert client.post("/v1/converse", json=bad).status_code == 422


def test_converse_request_shape_and_raw_reply(monkeypatch):
    monkeypatch.setenv("LLM_API_KEY", "secret")
    seen = {}

    def handler(request):
        seen["key"] = request.headers["x-api-key"]
        seen["body"] = json.loads(request.content)
        return httpx.Response(200, json={"content": [{"type": "text", "text": "{\"a\":1}"}]})

    mock_provider(monkeypatch, handler)
    history = [{"role": "assistant", "text": "reminder"}, {"role": "user", "text": "a"}]
    result = client.post("/v1/converse", json={**ASK, "history": history})
    assert result.json() == {"raw": "{\"a\":1}"}
    assert seen["key"] == "secret"
    assert seen["body"]["messages"] == [{"role": "user", "content": "a\nhello"}]


def test_provider_errors_are_not_echoed(monkeypatch):
    monkeypatch.setenv("LLM_API_KEY", "secret")
    mock_provider(monkeypatch, lambda r: httpx.Response(500, text="echo secret hello"))
    result = client.post("/v1/converse", json=ASK)
    assert result.status_code == 502
    assert "secret" not in result.text


def test_stt_and_tts(monkeypatch):
    monkeypatch.setenv("GNANI_API_KEY", "g")

    def handler(request):
        assert request.headers["X-API-Key-ID"] == "g"
        if request.url.path == "/stt/v3":
            assert b"te-IN" in request.content
            return httpx.Response(200, json={"success": True, "transcript": "hello"})
        assert json.loads(request.content)["audio_config"]["container"] == "wav"
        return httpx.Response(200, content=b"RIFFdata")

    mock_provider(monkeypatch, handler)
    stt = client.post("/v1/voice/stt", data={"language_code": "te-IN"},
                      files={"audio_file": ("a.wav", b"RIFF", "audio/wav")})
    assert stt.json() == {"transcript": "hello"}
    tts = client.post("/v1/voice/tts", json={"text": "hi", "language": "hi-IN"})
    assert tts.content == b"RIFFdata"


def test_large_audio_is_rejected(monkeypatch):
    monkeypatch.setenv("GNANI_API_KEY", "g")
    result = client.post("/v1/voice/stt", data={"language_code": "hi-IN"},
                         files={"audio_file": ("a.wav", b"0" * (proxy.MAX_AUDIO_BYTES + 1))})
    assert result.status_code == 413
