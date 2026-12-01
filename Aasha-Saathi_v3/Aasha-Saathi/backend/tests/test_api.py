import httpx
import pytest
from fastapi.testclient import TestClient

from backend.app import main
from backend.app.config import Settings, load_settings
from backend.app.gnani import GnaniClient

WAV = b"RIFF0000WAVEdata"


def client_with(handler=None, key="test-key"):
    settings = Settings(key, "https://api.vachana.ai", 3, "prisma-v3.0", "timbre-v3.0", "Lakshmi")
    transport = httpx.MockTransport(handler) if handler else None
    main.app.dependency_overrides[main.get_client] = lambda: GnaniClient(settings, transport)
    main._hits.clear()
    return TestClient(main.app)


@pytest.fixture(autouse=True)
def reset():
    yield
    main.app.dependency_overrides.clear()


def test_starts_without_key_and_serves_the_app(monkeypatch):
    monkeypatch.delenv("GNANI_API_KEY", raising=False)
    web = TestClient(main.app)
    assert web.get("/api/health").json() == {"status": "ok"}
    assert web.get("/api/config").json()["gnani_configured"] is False
    assert "<title>Aasha Saathi</title>" in web.get("/").text
    assert web.get("/js/main.js").status_code == 200


def test_placeholder_and_bad_timeout_are_ignored(monkeypatch):
    monkeypatch.setenv("GNANI_API_KEY", "your_gnani_api_key")
    monkeypatch.setenv("GNANI_TIMEOUT_SECONDS", "abc")
    assert load_settings().api_key == "" and load_settings().timeout == 3


def test_missing_key_message():
    response = client_with(key="").post("/api/tts", json={"text": "hi", "language": "hi-IN"})
    assert (response.status_code, response.json()) == (503, {"error": "key_not_set"})


def test_stt_request_matches_documented_shape():
    def handler(request):
        assert str(request.url) == "https://api.vachana.ai/stt/v3"
        assert request.headers["X-API-Key-ID"] == "test-key"
        body = request.content
        for part in (b'name="audio_file"', b"prisma-v3.0", b"indic-auto"):
            assert part in body
        return httpx.Response(200, json={"success": True, "transcript": "chest pain"})

    response = client_with(handler).post("/api/stt", files={"audio": ("a.wav", WAV)}, data={"language": "te-IN"})
    assert response.json()["transcript"] == "chest pain"
    assert response.json()["confidence"] is None


def test_tts_request_matches_documented_shape():
    def handler(request):
        import json
        assert request.url.path == "/api/v1/tts/inference"
        body = json.loads(request.content)
        assert body["model"] == "timbre-v3.0" and body["language"] == "te-IN"
        assert body["audio_config"]["container"] == "wav"
        return httpx.Response(200, content=WAV)

    response = client_with(handler).post("/api/tts", json={"text": "నమస్తే", "language": "te-IN"})
    assert response.content == WAV


@pytest.mark.parametrize("status", [400, 403, 429, 500, 503])
def test_provider_errors_are_hidden_behind_502(status):
    web = client_with(lambda r: httpx.Response(status, text="secret detail"))
    response = web.post("/api/tts", json={"text": "hi", "language": "en-IN"})
    assert response.status_code == 502 and "secret" not in response.text


def test_timeout_and_network_failure():
    def slow(request):
        raise httpx.ReadTimeout("slow", request=request)

    def down(request):
        raise httpx.ConnectError("down", request=request)

    assert client_with(slow).post("/api/tts", json={"text": "a", "language": "en-IN"}).status_code == 504
    assert client_with(down).post("/api/tts", json={"text": "a", "language": "en-IN"}).status_code == 502


def test_bad_responses():
    web = client_with(lambda r: httpx.Response(200, text="not json"))
    assert web.post("/api/stt", files={"audio": ("a.wav", WAV)}, data={"language": "en-IN"}).status_code == 502
    assert web.post("/api/tts", json={"text": "a", "language": "en-IN"}).status_code == 502


def test_input_validation_and_rate_limit():
    web = client_with(key="")
    assert web.post("/api/stt", files={"audio": ("a.mp3", b"ID3")}, data={"language": "en-IN"}).status_code == 415
    big = b"RIFF" + b"0" * main.MAX_AUDIO_BYTES
    assert web.post("/api/stt", files={"audio": ("a.wav", big)}, data={"language": "en-IN"}).status_code == 413
    assert web.post("/api/tts", json={"text": "x" * 501, "language": "en-IN"}).status_code == 422
    codes = [web.post("/api/tts", json={"text": "a", "language": "en-IN"}).status_code for _ in range(45)]
    assert codes[-1] == 429
