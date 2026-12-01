"""Exercises the real microphone code paths (the demo panel bypasses them).

  python tests/e2e_voice.py device http://localhost:3000   # stand-in SpeechRecognition
  python tests/e2e_voice.py gnani  http://localhost:3001   # server pointed at mock_gnani.py
"""
import json
import sys
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

MODE, URL = sys.argv[1], sys.argv[2]
EN = json.loads((Path(__file__).parents[1] / "web/assets/locales/en.json").read_text("utf-8"))["strings"]

FAKE_RECOGNITION = """
window.__heard = [];
window.SpeechRecognition = class {
  start() {
    const next = window.__heard.shift();
    if (!next) return;
    setTimeout(() => {
      this.onspeechstart?.();
      this.onresult?.({ results: [[{ transcript: next[0], confidence: next[1] }]] });
      this.onend?.();
    }, 150);
  }
  abort() {}
};
"""

with sync_playwright() as p:
    browser = p.chromium.launch(args=["--use-fake-ui-for-media-stream", "--use-fake-device-for-media-stream"]
                                + ([f"--use-file-for-fake-audio-capture={sys.argv[3]}"] if len(sys.argv) > 3 else [])
                                + ["--autoplay-policy=no-user-gesture-required"])
    context = browser.new_context(permissions=["microphone"])
    page = context.new_page()
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    if MODE == "device":
        page.add_init_script(FAKE_RECOGNITION)
    page.goto(URL)
    page.wait_for_selector("body[data-ready=true]")
    page.select_option("#f-lang", "en")
    if MODE == "device":
        page.evaluate("window.__heard = [['I feel alone', 0.9], ['yes', 0.9]]")
        page.click("#btn-sample")  # greets, then listens by itself
        expect(page.locator("#player")).to_be_visible(timeout=45000)
        page.evaluate("window.__heard = [['I have chest pain', 0.2], ['no', 0.95]]")
        page.click("#mic")
        expect(page.locator("#caption")).to_have_text(EN["emCancelled"], timeout=45000)
        print("PASS device recogniser: greeting -> mood -> music -> emergency -> cancel")
    else:
        calls = []
        page.on("response", lambda r: "/api/" in r.url and calls.append((r.url.rsplit("/", 1)[1], r.status)))
        page.click("#btn-sample")
        # The mock transcribes every recording as an emergency phrase.
        expect(page.locator("#screen")).to_have_attribute("data-screen", "emergency", timeout=45000)
        assert ("stt", 200) in calls and ("tts", 200) in calls, calls
        print("PASS gnani path: fake mic -> WAV -> /api/stt -> mock -> emergency; TTS via /api/tts")
    assert not errors, errors
    browser.close()
