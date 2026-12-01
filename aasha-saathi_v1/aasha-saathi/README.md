# Aasha Saathi – voice-first companion for elders (prototype)
```bash
docker compose up --build      # then open http://localhost:3000  (Chrome; mic works on localhost/HTTPS)
# or without Docker:  node server/index.js
```
Works with **no keys**. Optional: copy `.env.example` → `.env` and set Gnani / Groq / OpenRouter keys (status chip shows which voice is active).

## Try it in 30 seconds (no microphone)
Long-press the **🙏 logo** → demo panel → **▶ Run full demo** (greeting → reminder → scam → emergency → dashboard, in the language chosen under Family → Setup).

## What works
Voice loop (listen on open + mic tap) · 3 languages incl. mixed speech · mood (keywords + pace) · medicine reminders (20 s, one repeat, then missed + guardian notice) · Hanuman Chalisa / Gita · scam rules + Share-to-Aasha · emergency (ask, 10 s silence, 5 s countdown, simulated call + location) · guardian dashboard · confidence rules (<0.5, 0.5–0.75, >0.75, menu after 2 failures) · silence rule · cloud→device fallback + "Internet is slow" · offline (service worker, all logic on-device) · Demo Mode banner + activity log.

## Assumptions
- PWA instead of Flutter (Docker requirement); logic ports to Flutter later.
- Elder addressed by name from setup (default "Amma"); Demo Mode is always on (no real calls/WhatsApp).
- Gnani adapter in `server/index.js` must be checked against Gnani's docs; not tested without a key.
- Device speech recognition needs Chrome/Edge (Android Chrome fine); Telugu/Hindi TTS needs those voices installed on the device.
- Sample bhajan audio is not bundled; text is read aloud instead.
- Share-to-Aasha works after installing the PWA on Android (Web Share Target).
- Guardian dashboard shares the device in the prototype.
- Setup lives inside the Guardian screen (to keep to 5 screens). Not a medical device.
