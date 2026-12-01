# Technology
| Technology | Why | Licence / limits | Alternative |
|---|---|---|---|
| HTML, CSS, JavaScript modules | No build step, so fewer ways to fail at start | Open web standards | Flutter for a native Android app |
| PWA (manifest, service worker) | Install, offline shell, share target | Needs HTTPS off localhost; no reliable background alarms | Native Android |
| Web Speech API | Free fallback voice | Support and offline behaviour vary by browser; may send audio to the vendor | On-device Android speech, open Indic models |
| localStorage | Simple persistence | Per device and browser; not encrypted | IndexedDB, Hive, a cloud database |
| Python 3.12, FastAPI, Uvicorn | Small, validated API | MIT / BSD | Node, Go |
| HTTPX, python-multipart | Provider calls, audio upload | BSD / Apache-2.0 | requests |
| Gnani Vachana | Indian-language STT and TTS | Commercial; **pricing, quota and free tier not verified** | Bhashini, other cloud speech, device speech (each needs its own review) |
| Noto fonts | Reliable Telugu and Hindi rendering | SIL OFL | System fonts |
| Docker Compose | One-command start | Check Docker's terms for your organisation | Plain Python |
| node:test, pytest, Playwright | Tests | MIT / Apache-2.0 | Vitest |
