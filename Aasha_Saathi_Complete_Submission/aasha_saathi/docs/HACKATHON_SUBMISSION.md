# Hackathon submission
**Problem / Solution / Impact**: see README (impact = intended, not proven).
**Technology**: Flutter, Dart, Riverpod, Hive, speech_to_text, flutter_tts; optional FastAPI + cloud LLM.
**Dependencies / if an API is unavailable**: LLM down → rule engine; Gnani absent → device voice; mic denied → typed input; storage failure → in-memory.
**Demo**: `docs/DEMO_SCRIPT.md`.
## Deploy web (needs your account)
`flutter build web --release` then `firebase deploy --only hosting` (after `firebase login/init`), or drag `build/web` to Netlify / Cloudflare Pages. Verify: loads, refresh on any route, demo panel, language switch.
## GitHub
`git init && git add . && git commit -m "Aasha Saathi" && git remote add origin <url> && git push -u origin main`. Confirm no `.env`/keys.
## Checklists
- [ ] bootstrap + analyze + tests pass  - [ ] APK built  - [ ] web deployed (URL real)  - [ ] native-language review  - [ ] demo video  - [ ] deck PDF reviewed  - [ ] README accurate to what was verified
