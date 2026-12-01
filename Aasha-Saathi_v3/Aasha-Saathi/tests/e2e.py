"""Browser acceptance test: python tests/e2e.py [http://localhost:3000] [screenshot-dir]

Headless browsers have no speech recogniser, so sentences come from the demo panel,
which feeds the same pipeline as the microphone. Real timers are used.
"""
import json
import sys
import time
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

URL = sys.argv[1] if len(sys.argv) > 1 else "http://localhost:3000"
SHOTS = Path(sys.argv[2]) if len(sys.argv) > 2 else None
LOCALES = {c: json.loads((Path(__file__).parents[1] / f"web/assets/locales/{c}.json").read_text("utf-8"))["strings"]
           for c in ("te", "hi", "en")}
GREETING = {"te": 0, "hi": 1, "en": 2}


def shot(page, name):
    if SHOTS:
        SHOTS.mkdir(parents=True, exist_ok=True)
        page.screenshot(path=str(SHOTS / f"{name}.png"))


def run(browser, lang):
    s, start, stamps = LOCALES[lang], time.time(), []
    context = browser.new_context(viewport={"width": 412, "height": 915})
    page = context.new_page()
    errors, external = [], []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("console", lambda m: m.type == "error" and errors.append(m.text))
    page.on("request", lambda r: r.url.startswith(("http://", "https://")) and not r.url.startswith(URL) and external.append(r.url))
    caption = page.locator("#caption")
    mark = lambda label: stamps.append(f"{time.time() - start:6.1f}s  {label}")

    def demo(button):
        if not page.locator("#demo-panel").count():
            page.locator("#logo").hover()
            page.mouse.down()
            page.wait_for_timeout(850)  # long press
            page.mouse.up()
        page.locator(f"#{button}").click()

    def close_panel():
        if page.locator("#demo-panel").count():
            page.locator("#demo-close").click()

    page.goto(URL)
    page.wait_for_selector("body[data-ready=true]")
    page.select_option("#f-lang", lang)
    page.click("#btn-save")  # empty form must be rejected
    expect(page.locator(".error")).to_be_visible()
    page.click("#btn-sample")
    mark("started, sample setup saved")
    # The button is re-rendered as the app starts talking, so measure inside the page.
    expect(page.locator("#mic")).to_be_visible()
    size = page.evaluate("[document.querySelector('#mic').offsetWidth, document.querySelector('#mic').offsetHeight]")
    assert size == [140, 140], size
    shot(page, f"{lang}-1-home")

    demo(f"demo-{GREETING[lang]}")
    expect(caption).to_have_text(s["greeting"].replace("{name}", "Lakshmi (sample)"))
    mark("greeting answered in chosen language")

    demo("demo-reminder")
    expect(caption).to_have_text(s["medReminder"].replace("{medicine}", "BP"))
    close_panel()
    shot(page, f"{lang}-2-medicine")
    demo("demo-3")
    expect(page.locator("#dose-status")).to_have_text(s["status_taken"])
    mark("medicine reported taken (mixed-language sentence)")

    demo("demo-7")
    expect(caption).to_have_text(s["scamWarn"])
    close_panel()
    expect(page.locator("#scam-result")).to_contain_text(s["risk_high"])
    shot(page, f"{lang}-3-scam")
    mark("scam warning")

    demo("demo-8")
    expect(caption).to_have_text(s["emAsk"])
    demo("demo-9")
    expect(page.locator("#countdown")).to_be_visible()
    close_panel()
    shot(page, f"{lang}-4-countdown")
    page.set_viewport_size({"width": 360, "height": 640})
    cancel = page.locator("#btn-cancel").bounding_box()
    assert cancel["y"] + cancel["height"] <= 640, cancel
    page.set_viewport_size({"width": 412, "height": 915})
    began = time.time()
    expect(page.locator("#sim-actions li")).to_have_count(3, timeout=9000)
    waited = time.time() - began
    assert 3.0 < waited < 6.5, waited
    expect(page.locator("#sim-actions")).to_contain_text("SIMULATED call to 112")
    shot(page, f"{lang}-5-sent")
    mark("five-second countdown, simulated call and two alerts")

    page.click("#btn-home")
    page.click("#btn-dashboard")
    expect(page.locator("#d-doses")).to_contain_text(s["status_taken"])
    expect(page.locator("#d-scams")).to_contain_text(s["risk_high"])
    expect(page.locator("#d-emergencies")).to_contain_text(s["status_alerted"])
    expected = s["summaryLine"].format(taken=1, missed=0, mood="-", scams=1, emergencies=1)
    expect(page.locator("#summary p")).to_have_text(expected)
    page.click("#btn-summary")
    expect(page.locator("#d-activity")).to_contain_text("SIMULATED WhatsApp notice")
    shot(page, f"{lang}-6-dashboard")
    mark("dashboard shows medicine, scam and emergency")
    assert page.evaluate("document.documentElement.scrollWidth <= window.innerWidth"), "horizontal scroll"

    page.reload()
    page.wait_for_selector("body[data-ready=true]")
    expect(page.locator("#setup")).to_have_count(0)
    page.click("#btn-dashboard")
    expect(page.locator("#d-emergencies")).to_contain_text(s["status_alerted"])
    mark("data survives reload")

    demo("demo-apifail")
    expect(page.locator("#d-activity")).to_contain_text(s["slow"])
    demo("demo-offline")
    expect(page.locator("#banner")).to_contain_text(s["offline"])
    demo("demo-lowconf")
    expect(caption).to_have_text(s["unclear"])
    demo("demo-lowconf")
    expect(caption).to_have_text(s["menu"])
    demo("demo-6")
    expect(page.locator("#player")).to_be_visible()
    mark("API failure, offline, low confidence, spiritual sample")
    close_panel()
    shot(page, f"{lang}-7-player")
    for family, sample in {"te": [("Noto Te", "అ")], "hi": [("Noto Hi", "अ")], "en": []}[lang]:
        loaded = page.evaluate("([f, t]) => document.fonts.load(`700 28px \"${f}\"`, t).then(r => r.length)", [family, sample])
        assert loaded == 1, family

    # Android Share-to-Aasha arrives as a query string.
    page.goto(f"{URL}/?text=You%20won%20a%20lottery.%20Share%20OTP")
    expect(page.locator("#scam-result")).to_contain_text(s["risk_high"])
    assert "?" not in page.url
    mark("shared text checked")

    # Real network loss: the service worker must still serve the app.
    page.evaluate("navigator.serviceWorker.ready")
    context.set_offline(True)
    page.reload()
    page.wait_for_selector("body[data-ready=true]")
    expect(page.locator("#banner")).to_contain_text(s["offline"])
    demo("demo-8")
    expect(caption).to_have_text(s["emAsk"])
    page.locator("#btn-em-no").click()
    mark("reloaded with network off; emergency detection works")

    total = time.time() - start
    assert not external, external
    real = [e for e in errors if "ERR_INTERNET_DISCONNECTED" not in e]
    assert not real, real
    assert total < 180, total
    print(f"PASS [{lang}] {total:.1f}s")
    print("\n".join(stamps))
    context.close()


with sync_playwright() as p:
    browser = p.chromium.launch()
    for language in ("te", "hi", "en"):
        run(browser, language)
    browser.close()
