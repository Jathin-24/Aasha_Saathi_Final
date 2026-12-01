# Source brief (verbatim requirements, condensed only where noted)

## A. Product spec ("Aasha Saathi")
Build a working prototype of a voice-first app for elderly people in India. Where unspecified, make a sensible choice and list assumptions in the README.

**Original stack request:** Flutter (Android) + Hive. **Hackathon override:** a Docker-runnable web app is mandatory, so this repo is a PWA (see ARCHITECTURE.md → "Why PWA").
- Voice via a `VoiceProvider` interface. Primary: Gnani AI STT+TTS (key/base URL from .env, placeholders only). Fallback: on-device speech recognition + TTS when offline, API fails, or key missing.
- Restricted services (WhatsApp sending, real emergency calls) run in labelled **Demo Mode**: simulated + logged in an in-app activity log.
- Languages: fully Telugu, Hindi, English. Elder picks one main language; app always replies in it; understands all three, even mixed ("Aasha, naa BP tablet teesukunna"). One strings file per language; new languages need no code change. Every reply shown as a large caption.
- Hidden demo panel (long-press logo) injects sample sentences – no microphone needed.
- Users: Elder (65+, alone, weak eyesight, shaky hands, low tech comfort); Guardian (son/daughter) sees alerts on a simple dashboard.
- **Only 5 screens:** Home, Medicine Reminder, Scam Check, Emergency, Guardian Dashboard. Home: one 140dp mic button, 28pt+ text, high contrast, no menus. App listens on opening and on mic tap.
- Setup (guardian, once): elder's name, language, medicines+times, two guardian numbers, one emergency number.

**Voice flow**
1. Greeting: "Aasha, good morning." → TE "శుభోదయం అమ్మా! ఈ రోజు ఎలా ఉన్నారు?" / HI "सुप्रभात अम्मा! आज आप कैसी हैं?"
2. Mood: detect from keywords ("tired","alone") and speech pace → log Good/Low/Unwell. If Low offer bhajan or chat.
3. Medicine: at scheduled time HI "अम्मा, BP की गोली का समय हो गया है। खा ली?" "Yes, taken" marks taken. No reply in 20 s → one repeat; second miss logs "missed" and notifies guardian.
4. Spiritual/music: "Play Hanuman Chalisa", "Read a Gita verse" → bundled sample audio/text, then "Another one?"
5. Scam check: "check this message" + read aloud, or Android Share-to-Aasha. Rule-based: OTP, KYC, "account blocked", "lottery", shortened links. TE "జాగ్రత్త! ఇది మోసపు మెసేజ్ లాగా ఉంది. లింక్ నొక్కకండి." Guardian notified.
6. Emergency: trigger words in all 3 languages ("chest pain","dizzy","fell down"). Ask once HI "अभी दर्द है? हाँ या नहीं बताइए।" "Yes" or 10 s silence → emergency screen, 5 s countdown, simulated call + location alert to both guardians.
7. Evening summary on Guardian Dashboard: medicines taken/missed, mood, scam alerts, emergencies.

**Failure handling**
- Noise: confidence < 0.5 → "I couldn't hear you clearly, please say it again" (elder's language). After two failures: "Say one for medicine, two for music, three for help."
- Accents: 0.5–0.75 → repeat back, ask yes/no. > 0.75 act directly.
- Mixed languages: match keywords across all three, reply in chosen one.
- Misheard commands: confirm before calling/messaging anyone, except emergencies.
- Silence: wait 8 s, ask once gently, then stay quiet.
- API failure / slow (> 3 s): switch silently to fallback, say "Internet is slow, I am still here" once.
- Offline: reminders, emergency detection, keyword matching must still work.

**Acceptance test:** full flow (greeting, reminder, scam check, emergency, dashboard) in Demo Mode in < 3 minutes, in any of the 3 languages.

## B. Round 1 – Idea (summary of submitted text)
Problem: millions of 65+ Indians living alone face loneliness, forget BP/diabetes medicines, hide symptoms (dizziness, chest pain) so as not to worry children, and fall for fake WhatsApp links/scam calls because poor eyesight, shaky hands and English menus make phones hard. Product: friendly local-language voice buddy – chats, plays devotional songs, reads Bhagavad Gita / Quran / preferred spiritual books, reminds to eat and take medicines, listens to feelings, warns about scams, turns daily WhatsApp codes/messages into a simple family summary, and triggers emergency call + guardian alert for chest pain, severe dizziness, slurred speech, missed critical calls. Why voice-first: seniors can't type, search or check links on small screens; voice also reveals tiredness/sadness/distress.

## C. Round 1 – Impact (summary)
Beneficiaries: elders 65+ living alone (India ≈150 M aged 60+) and their remote children. First target: 10,000 elders in Telangana, Andhra Pradesh, Maharashtra (Telugu, Hindi, English). Success signals over a 3-month pilot: ≥80% doses confirmed taken vs week-1 baseline; ≥90% flagged scams not acted on; emergency alerts to guardians ≤30 s; ≥60% elders speak to app most days after month 1; UCLA 3-item loneliness score improves wk1→month 3; ≥70% guardians feel more confident. Risks: misrecognised accent/mixed language → missed emergency or false alarms; privacy of health/voice data. Mitigation: confirm before non-emergency actions, always err toward alerting, test with real elders across dialects, keep data on device. Not a medical device – an early-warning companion.

## D. Hackathon Round 2 (27–30 Nov; submit once by 30 Nov 11:59 pm)
Build a working voice-first prototype for India; one core flow end to end. Themes: Public infrastructure & civic services · **Healthcare access (our pick)** · Inclusive education · Livelihoods & small business · Everyday access for all.
Submit: (1) public GitHub code; (2) YouTube demo ≤3 min (public/unlisted); (3) pitch deck PDF (text, not images): problem & solution, who it's for + numbers, what it depends on (voice tools/models/services + what if costly/stops), launch plan; (4) optional live link (small bonus).
Code rules: public repo; `docker-compose.yml` starting the app with one command; port exposed in compose, must show the app (not a default server page); starts and shows main screen **without any secret keys** (show "key not set" instead); `.env.example` with placeholders, must start without `.env`; ≥300 lines of own code written during the hackathon.

## E. Owner's extra requests
Zip with architecture, folder structure, runnable & working core feature; everything free-tier (Gnani voice, Groq/OpenRouter/Ollama-cloud for parsing, Supabase/Neon optional); nice colour palette; master prompt for ChatGPT/another Claude to continue; demo-video script; pitch deck; launch plan; dockerised; low token use.
