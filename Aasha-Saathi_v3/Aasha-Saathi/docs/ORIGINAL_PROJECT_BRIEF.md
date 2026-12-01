# Original project brief
The three source documents supplied for this build, reproduced in full: the Round 1 submission with the Round 2 hackathon rules, the first build specification, and the master build instruction.
The goals in them are **targets**, not results. Where the build differs, see `DEVELOPMENT_STATUS.md`.

---

## Round 1 submission and Round 2 rules

````text
Idea
SubmittedQuality check passed · Evaluation pending
What was asked

The problem is that millions of elderly parents living alone in India face a silent daily struggle. They feel deeply lonely, forget their daily pressure or diabetes medicines, and hide symptoms like dizziness or chest pain because they do not want to worry their busy children. At the same time they easily fall for fake WhatsApp links and scam calls because poor eyesight, shaky hands, and English phone menus make smartphones hard to use.

Who has it, where, and how often? Senior citizens aged 65 and older living alone across Indian cities and towns, especially parents whose children work away from home or abroad, face this loneliness,Health risks and scam threats are inside their homes multiple times every single day, from morning routines to quiet evenings.

The voice-first product, Aasha Saathi, is a friendly local-language voice buddy that keeps elders company and looks after their health. Speaking normally in Telugu, Hindi, or their mother tongue, it chats with them to pass the time, plays devotional songs, and reads verses from Baghavadgita or the Quran or preferred  spiritual books whenever they ask. Throughout the day it gently reminds them to eat and take their medicines. Listens when they share how they are feeling and it warns them out loud if a message or link looks like a scam. It turns normal daily WhatsApp codes into a simple WhatsApp summary for their family ,while serious warning signs like chest pain, severe dizziness, slurred speech, or missed critical calls trigger an immediate emergency call and alert to their  guardians.

Why voice comes first? Voice is the main way they use it because seniors with weak eyesight, joint pain, or low tech comfort cannot type health updates, search spiritual books, or check suspicious links on small screens. Just talking naturally in their own language removes every single barrier and picks up  tiredness ,sadness or distress in their voice that a text app completely miss. 
320 words · Last saved by Zuveriya Tabassum Shaik
Done

Impact
SubmittedQuality check passed · Evaluation pending
What was asked

Who benefits and how many? 
The main beneficiaries are elderly Indians aged 65 and above who live alone or spend most of the day alone, especially those whose children work in another city or abroad. India has roughly 150 million people aged 60+, and surveys suggest several million of them live alone. Their numbers are growing every year.

Our first target is 10,000 elders in Telangana, Andhra Pradesh, and Maharashtra, in Telugu, Hindi, and English. The second group is their sons and daughters who currently worry from far away and have no way to see how their parents are doing. 

What changes for them?

Today an elder who forgets a tablet, feels dizzy, or gets a suspicious message usually deals with it alone because typing, reading small text, and English menus are hard. Many also hide problems so their children won't worry.

With AashaSaathi they simply talk. The app reminds them about medicines in their own language, keeps them company, plays devotional music, and warns them about scam messages.

If they mention chest pain or sound distressed. It starts an emergency alert within seconds. Families receive a short daily summary instead of finding out days later that something went wrong. The elder keeps their independence and the family gets peace of mind. 

How we would know it worked? 

We would track these signals during a 3-month pilot. 
- Medicine adherence: at least 80% of scheduled doses confirmed taken, compared with each elder's baseline in the first week.
- Scam protection: at least 90% of flagged scam messages not acted on, based on guardian confirmation.
- Emergency response: alerts sent to guardians within 30 seconds of confirmed emergency.
- Engagement: at least 60% of elders speaking to the app on most days after 1 month.
- Loneliness: a simple 3-question loneliness score, such as the UCLA loneliness scale, improving between week 1 and month 3.
- Family trust: at least 70% of guardians saying they feel more confident about their parent's safety.

Main risk:

The biggest risk is getting it wrong in a critical moment. If speech recognition misunderstands a regional accent or a mixed-language sentence, the app could miss a real emergency or raise too many false alarms. Families would then stop trusting it.

A second risk is privacy because the app handles health and voice data of vulnerable people.

We would reduce these risks by confirming before any non emergency action, always erring towards alerting in an emergency, testing with real elders across dialects before launch, and keeping data on the device wherever possible.

Finally AashaSaathi supports elders but does not replace doctors or family. It is an early warning companion not medical care. 
445 words · Last saved by Zuveriya Tabassum Shaik
Done

Build a working voice-first prototype for India.
One core flow that works end to end. Not a full product.
Start your submission→
Wed, 25 Nov
The brief
The main task in your product is done by speaking. Think of something people in India do today by typing, tapping or filling forms, and make it work by voice.
Choose one theme, then a real problem within it. Extend your Round 1 idea or start a new one.
Pick one theme
Public infrastructure and civic services
Healthcare access
Inclusive education
Livelihoods and small business
Everyday access for all
What you submit
See all rules →

1
Code on GitHub
Public, and starts without any secret keys.
2
YouTube demo
Public or unlisted, up to 3 minutes, showing your product working.
3
Pitch deck
A PDF covering the problem, your users, what it depends on and your launch plan.
4
Live link
Optional. A small bonus if it works.

Round 2 · 27–30 Nov
Build requirements
Build a working prototype, not a full product. You will build the full version at the finale. Send us three things. A live link is optional. You can submit only once, by 30 Nov, 11:59 pm.
1 · Your code on GitHub
We start your app from this code. If it does not start, your build cannot move ahead, so check each point:

Keep your GitHub project public, so we can open it.
Add a Docker setup file (docker-compose.yml). It lets us start your app with one command.
Open your app on a port in docker-compose.yml (for example ports: - 3000:3000). We open that port, and it must show your app, not a default server page.
Your app must start and show its main screen without any secret keys (like an OpenAI or Google key). We do not add keys for you. If a feature needs one, it can show a “key not set” message.
If your app uses environment variables, add a .env.example with placeholder values. Your app must start without a .env file.
Write your own code during the hackathon, about 300 lines or more. A starter template with only small changes will not pass.

2 · Demo video on YouTube
Public or unlisted, 3 minutes or less. Show your product working.
3 · Pitch deck (PDF)
We read the words in your deck, not the pictures, so write your key points as text. Cover:

Problem and solution: who has the problem and how your product solves it
Who it is for: who your users are and how many of them there could be
What it depends on: the voice tools, AI models or other services you use, and what happens if they get costly or stop working
Launch plan: how you will reach your first users and grow

4 · Live link (optional)
A link where anyone can try your product. You get a small bonus if it works. Not having one never counts against you. You host it yourself.
Tip: before you submit, ask a friend to download your code from GitHub and start it. If it works for them, it will work for us.
````

---

## Build specification

````text
Build a working prototype of "Aasha Saathi", a voice-first Android app for elderly people in India. Do not ask me questions. Where something is unspecified, make a sensible choice and list your assumptions in a README.

Stack: Flutter (Android), local storage with Hive. Voice runs through a VoiceProvider interface:

Primary: Gnani AI speech-to-text and text-to-speech, following Gnani's official API docs. Read the API key and base URL from a .env file (placeholders only).
Fallback: on-device speech_to_text and flutter_tts, used when offline, when the API fails, or when the key is missing.

Restricted services (WhatsApp sending, real emergency calls) run in a labelled Demo Mode that simulates them and logs to an in-app activity log.

Languages: Build fully for Telugu, Hindi and English. The elder picks one main language, and the app always replies in it. The app understands all three, even mixed in one sentence like "Aasha, naa BP tablet teesukunna". Keep all replies in one strings file per language, so more Indian languages can be added later without code changes. Show every reply as a large caption.

Demo panel: A hidden panel (long-press the logo) with buttons that inject sample sentences, so testing needs no microphone.

Users:

Elder, 65+, living alone, weak eyesight, shaky hands, low tech comfort.
Guardian (son or daughter), who sees alerts on a simple dashboard.

Screens (only these 5): Home, Medicine Reminder, Scam Check, Emergency, Guardian Dashboard. Home has one 140dp microphone button, 28pt+ text, high contrast, no menus. The app listens on opening and on tapping the mic.

Setup (guardian, once): Elder's name, language, medicines with times, two guardian numbers, one emergency number.

Voice flow:

Greeting. Elder: "Aasha, good morning." App (Telugu): "శుభోదయం అమ్మా! ఈ రోజు ఎలా ఉన్నారు?" App (Hindi): "सुप्रभात अम्मा! आज आप कैसी हैं?"
Mood. Detect mood from keywords ("tired", "alone") and speech pace. Log Good, Low or Unwell. If Low, offer a bhajan or a chat.
Medicine reminder. At the scheduled time, the app says (Hindi): "अम्मा, BP की गोली का समय हो गया है। खा ली?" Elder: "Yes, taken" marks it taken. No reply in 20 seconds means one repeat. A second miss logs "missed" and notifies the guardian.
Spiritual and music. "Play Hanuman Chalisa" or "Read a Gita verse." Play bundled sample audio and text, then ask "Another one?"
Scam check. Elder says "check this message" and reads it aloud, or uses Android's Share-to-Aasha. Rule-based detection flags OTP, KYC, "account blocked", "lottery" and shortened links. App (Telugu): "జాగ్రత్త! ఇది మోసపు మెసేజ్ లాగా ఉంది. లింక్ నొక్కకండి." The guardian is notified.
Emergency. Trigger words in all three languages: "chest pain", "dizzy", "fell down". App asks once (Hindi): "अभी दर्द है? हाँ या नहीं बताइए।" A "yes", or 10 seconds of silence, opens the emergency screen with a 5-second countdown. The app then simulates the call and sends a location alert to both guardians.
Evening summary. The Guardian Dashboard shows medicines taken or missed, mood, scam alerts and emergencies.

When things go wrong:

Noise: Use the provider's confidence score. Below 0.5, say "I couldn't hear you clearly, please say it again" (in the elder's language). After two failures, offer "Say one for medicine, two for music, three for help."
Accents: At 0.5 to 0.75, repeat back and ask yes or no. Above 0.75, act directly.
Mixed languages: Match keywords across all three languages, and always reply in the chosen one.
Misheard commands: Confirm before calling or messaging anyone, except in emergencies.
Silence: Wait 8 seconds, ask once gently, then stay quiet.
API failure or slow network (over 3 seconds): Switch silently to the fallback and say "Internet is slow, I am still here" once.
Offline: Reminders, emergency detection and keyword matching must still work.

Acceptance test: Run the full flow (greeting, reminder, scam check, emergency, dashboard) in Demo Mode in under 3 minutes, in any of the three languages.
````

---

## Master build instruction

````text
# MASTER BUILD INSTRUCTION — AASHA SAATHI
## Voice-First Elderly Care Assistant | India | Hackathon Round 2 Prototype

You are acting as a principal software architect, senior Flutter developer, Python backend engineer, AI/voice engineer, UI/UX designer, QA engineer and technical documentation specialist.

Your job is to BUILD the actual Aasha Saathi application and deliver a complete, verified ZIP archive.

This is an implementation task, not a brainstorming, planning or architecture-only task.

Do not stop after generating a plan. Do not give me isolated code snippets. Do not ask me questions. Make sensible engineering decisions, document your assumptions and complete the deliverables.

---

# PART 1 — AUTHORITATIVE PROJECT CONTEXT

Project name: Aasha Saathi

Tagline: Your voice-first companion, health reminder and safety assistant.

Target users:
- Elderly Indian citizens aged 65 and above.
- Elderly people living alone or spending most of their day alone.
- Parents whose children work in other cities or countries.
- Guardians, sons and daughters who want to monitor their parents' well-being.

Initial target geography:
- Telangana.
- Andhra Pradesh.
- Maharashtra.

Initial languages:
- Telugu.
- Hindi.
- English.

## Original problem statement

Millions of elderly parents living alone in India face a silent daily struggle. They experience loneliness, forget daily pressure or diabetes medicines, and sometimes hide symptoms like dizziness or chest pain because they do not want to worry their busy children.

They also face fake WhatsApp links and scam calls because poor eyesight, shaky hands and English phone menus make smartphones difficult to use.

These problems occur inside their homes throughout the day, from morning routines to quiet evenings.

## Proposed solution

Aasha Saathi is a friendly, local-language, voice-first AI companion.

An elderly person should be able to talk naturally in Telugu, Hindi or English.

The application should:

- Provide friendly conversations and companionship.
- Support devotional music and spiritual reading.
- Remind users to eat and take medicines.
- Listen to health-related concerns.
- Identify emergency keywords.
- Detect suspicious messages through rule-based scam detection.
- Read messages aloud where supported.
- Help elders understand suspicious links and messages.
- Generate daily family summaries.
- Provide emergency alerts to guardians.
- Make smartphone interaction possible without complicated typing or navigation.

The system is an early-warning and companionship tool. It is not a doctor, medical diagnostic device or replacement for family members.

## Impact goals

The initial target is 10,000 elderly users across Telangana, Andhra Pradesh and Maharashtra.

The intended impact indicators for a three-month pilot are:

- At least 80% of scheduled medicine doses confirmed taken.
- At least 90% of flagged scam messages not acted upon, verified through guardian confirmation.
- Emergency alerts delivered to guardians within 30 seconds of a confirmed emergency in supported conditions.
- At least 60% of participating elders engaging on most days after one month.
- Improvement in a short loneliness questionnaire between the first week and third month.
- At least 70% of guardians reporting increased confidence in their parent's safety.

These are TARGETS, not already proven results. Never present them as achieved outcomes.

## Main product philosophy

VOICE FIRST.

An elderly user should not have to type, search through menus, or understand complicated smartphone interfaces to use the main functionality.

The application should understand natural speech, including mixed-language Indian sentences.

Example:

"Aasha, naa BP tablet teesukunna."

The user can speak naturally. The app understands the medicine confirmation and replies in their selected language.

---

# PART 2 — STRICT DEVELOPMENT SCOPE

Build a working prototype, not a complete commercial healthcare product.

The primary objective is one complete, demonstrable end-to-end workflow.

Prioritize:

1. Voice interaction.
2. Medicine reminders.
3. Scam message detection.
4. Emergency identification and alert simulation.
5. Guardian dashboard.

All five must be demonstrable without paid APIs or physical hardware.

The prototype must operate in Demo Mode without any secret keys.

Do not spend time implementing unrelated advanced features before these workflows work.

---

# PART 3 — TECHNOLOGY STACK

Use the following stack unless a genuine technical incompatibility requires a documented alternative.

## Android application

- Flutter.
- Dart.
- Material 3.
- Hive for local persistent storage.
- Flutter localization using separate language resource files.
- Android notification support.
- Android share intent integration.

## Backend

- Python.
- FastAPI.
- REST APIs.
- Pydantic validation.
- Provider abstraction.
- Optional WebSocket support if needed.

The backend is primarily used for protected external service integration, particularly Gnani AI.

## Voice

Implement this interface in Flutter:

VoiceProvider

Required implementations:

1. GnaniVoiceProvider.
2. LocalVoiceProvider.
3. DemoVoiceProvider.

### Primary provider: Gnani AI

Use Gnani AI for:

- Speech-to-text.
- Text-to-speech.

Read the official Gnani documentation before implementing requests.

Verify:
- Authentication method.
- Endpoint URLs.
- Request payloads.
- Response formats.
- Audio encoding.
- Supported languages.
- Error handling.
- Timeout handling.

Do not invent API endpoints or request formats.

Keep credentials on the backend. Never expose the Gnani API key inside the Android application or frontend bundle.

Read configuration from backend environment variables.

Provide placeholders in `.env.example`.

If credentials are unavailable, the application must still start and work in Demo Mode.

### Fallback provider

Use:

- `speech_to_text` for device speech recognition.
- `flutter_tts` for device text-to-speech.

Use local voice processing when:
- Gnani credentials are missing.
- Internet connectivity is unavailable.
- The API fails.
- API latency exceeds three seconds.
- The external provider is unavailable.

The fallback should be selectable and testable.

The user should not encounter a broken interface when a provider fails.

### Demo provider

Implement a deterministic provider that supports the complete demo flow without a microphone, Internet connection or API key.

It must support injected sample utterances.

---

# PART 4 — LANGUAGES AND LOCALIZATION

Fully support:

- Telugu.
- Hindi.
- English.

The user chooses one primary language during initial setup.

The application must:

- Understand relevant commands in all three languages.
- Support mixed-language input.
- Reply consistently in the selected primary language.
- Show every spoken response as a large text caption.
- Store translations separately from business logic.

Create:

`assets/locales/te.json`
`assets/locales/hi.json`
`assets/locales/en.json`

Also create language-specific keyword dictionaries.

Include translations for:

- Greetings.
- Medicine reminders.
- Medicine confirmations.
- Mood responses.
- Scam warnings.
- Emergency questions.
- Emergency instructions.
- Low-confidence responses.
- Offline messages.
- Listening messages.
- Confirmation prompts.
- Dashboard labels.
- Setup labels.
- Error messages.
- Spiritual and music prompts.

Do not hardcode user-facing sentences throughout Dart files.

Adding another Indian language should primarily require a new translation file and keyword dictionary, not modifications throughout the business logic.

Use UTF-8 and verify Telugu and Hindi rendering on the UI.

---

# PART 5 — EXACT APPLICATION SCREENS

Implement only these five primary screens:

1. Home.
2. Medicine Reminder.
3. Scam Check.
4. Emergency.
5. Guardian Dashboard.

Do not create unnecessary primary screens.

Initial guardian setup may be implemented as a guided first-run overlay or setup flow within the existing application structure.

## A. HOME

The home screen is the most important screen.

Design requirements:

- One prominent microphone button.
- Microphone button approximately 140dp.
- Main text at least 28sp.
- High contrast.
- Large touch targets.
- Simple layout.
- Minimal visual distractions.
- Clear listening and speaking indicators.
- Large captions showing the assistant's replies.
- Clear microphone permission and listening status.
- Obvious stop-listening action.

The app should greet the user on opening after permissions and initial setup.

Tapping the microphone starts voice interaction.

Do not leave the microphone continuously recording in the background.

Clearly communicate when the app is listening.

## B. MEDICINE REMINDER

Support:

- Medicine name.
- Medicine category, if provided.
- Scheduled time.
- Daily schedule.
- Taken status.
- Missed status.
- Confirmation history.

Initial setup should allow guardians to configure medicines.

Example:

"Amma, BP tablet time. Have you taken it?"

If the elder says "Yes, taken", record the dose as taken.

If no response is received within 20 seconds:
- Repeat the reminder once.
- If there is still no response, record the dose as unconfirmed/missed.
- Generate a guardian notification in Demo Mode.

Use Android local notifications and persistent scheduling where supported.

Do not claim that a reminder proves the medicine was physically consumed.

## C. SCAM CHECK

Support two input methods:

1. Voice: user reads a suspicious message aloud.
2. Android Share-to-Aasha: user shares message text from another application.

Implement a rule-based detector.

Flag relevant patterns such as:

- OTP requests.
- KYC update demands.
- Account blocked warnings.
- Lottery or prize claims.
- Suspicious shortened URLs.
- Requests for banking credentials.
- Urgent payment requests.
- Suspicious remote-access instructions.

Support Telugu, Hindi and English keyword patterns.

Return:

- Risk level.
- Detected reason.
- Recommended action.
- User-friendly voice response.
- Guardian notification event.

Do not automatically open suspicious URLs.

Do not claim the detector identifies every scam.

Use a transparent rule-based system for this prototype rather than depending on an external LLM.

## D. EMERGENCY

Support emergency phrases in Telugu, Hindi and English.

Examples:

- Chest pain.
- Severe dizziness.
- Fell down.
- Can't breathe.
- Slurred speech.
- Other explicitly configured warning phrases.

Emergency detection must be independent of the external AI API so that it works offline.

When a trigger is detected:

1. Identify the suspected emergency.
2. Ask a short confirmation question in the selected language.
3. Provide an accessible Yes/No response.
4. Handle ambiguous or low-confidence input safely.
5. Open the Emergency screen.
6. Display a visible five-second countdown.
7. Allow cancellation when the situation is not an emergency.
8. Log the event.
9. In Demo Mode, simulate the call and notifications to both guardians.
10. Show the simulated action in the activity log.

The countdown and confirmation behavior must be consistent and testable.

Do not make real phone calls or send actual WhatsApp messages in the prototype.

Important safety requirements:

- Do not rely solely on silence to establish an emergency.
- Do not treat uncertain speech recognition as confirmed medical information.
- Never delay emergency assistance in a real emergency.
- Clearly label all simulated emergency operations.
- Do not present the application as a certified emergency response service.

For a real deployment, actual emergency escalation requires a separately verified integration, explicit user consent and a tested escalation policy.

## E. GUARDIAN DASHBOARD

Show:

- Elder's name.
- Selected language.
- Medicine schedule.
- Taken and missed doses.
- Mood logs.
- Scam alerts.
- Emergency events.
- Last activity.
- Daily summary.

Include two guardian contact numbers and one emergency number in the initial configuration.

Use local persistence.

Demo notifications should appear in a visible activity log.

Do not show fabricated statistics as actual measurements.

---

# PART 6 — MOOD AND COMPANIONSHIP

Implement a lightweight mood classification system.

Recognize relevant words and expressions in Telugu, Hindi and English.

Categories:

- Good.
- Low.
- Unwell.

Use simple keyword matching and optional speech-pacing indicators.

Never claim to diagnose depression, anxiety or a medical condition.

If the mood is Low:

- Offer a friendly conversation.
- Offer devotional music.
- Offer a spiritual reading.
- Ask whether the elder wants to talk.

The companion must use short, respectful and reassuring language.

Avoid infantilizing elderly users.

---

# PART 7 — SPIRITUAL AND MUSIC FEATURES

Support voice commands such as:

- Play Hanuman Chalisa.
- Read a Gita verse.
- Read a Quran passage.
- Play devotional music.
- Stop audio.
- Play another one.

Bundle sample audio and text for the demonstration.

Use original or properly licensed/public-domain resources only.

Where full licensed content is unavailable, provide short original sample content and clearly document the limitation.

Do not invent quotations and attribute them to religious scriptures.

Display readable text alongside audio.

Provide controls for play, pause and stop.

---

# PART 8 — INITIAL GUARDIAN SETUP

The initial configuration should collect:

- Elder's name.
- Primary language.
- Medicine names.
- Medicine schedules.
- Two guardian phone numbers.
- One emergency phone number.

Persist configuration locally using Hive.

Provide basic validation.

Allow configuration to be edited later.

Do not require account registration or external authentication for the offline demonstration.

Clearly distinguish demo data from real personal data.

---

# PART 9 — DEMO MODE

This is a critical hackathon requirement.

Create a hidden demonstration panel activated by long-pressing the Aasha Saathi logo.

The panel should provide buttons that inject predefined sample utterances.

At minimum, provide:

1. Telugu greeting.
2. Hindi greeting.
3. English greeting.
4. Medicine confirmation.
5. Missed medicine response.
6. Low mood statement.
7. Spiritual content request.
8. Scam message.
9. Emergency phrase.
10. Emergency confirmation.
11. Offline/API failure simulation.
12. Low speech-confidence simulation.

Demo Mode must exercise the same business logic as normal user interaction.

Do not create a separate fake workflow just for the demo.

The injected sentences should pass through the same command processing, classification, state management, storage and event-generation components used by actual voice input.

Clearly label the demo panel as a testing tool.

---

# PART 10 — VOICE PROCESSING AND ERROR HANDLING

Implement a deterministic processing pipeline:

Audio/Input
→ Voice Provider
→ Transcription
→ Confidence Evaluation
→ Language-Aware Normalization
→ Intent Detection
→ Safety Classification
→ Confirmation if Required
→ Action Execution
→ Local Persistence
→ Voice Response
→ Large Caption Display
→ Activity Log

Confidence rules:

Below 0.50:
- Ask the user to repeat.
- Do not perform high-risk actions.

Between 0.50 and 0.75:
- Repeat the interpreted intent.
- Ask for yes/no confirmation.

Above 0.75:
- Process low-risk commands directly.
- High-risk actions still require the configured confirmation policy.

If two recognition attempts fail:
Offer simple numbered choices:
- One: Medicine.
- Two: Music.
- Three: Help.

Silence:
- Wait eight seconds.
- Ask once gently.
- Return to the listening-ready state.

API failure:
- Switch to fallback provider.
- Show a brief localized message that Internet is slow.
- Continue locally.

Offline:
- Medicine reminders continue.
- Emergency keyword detection continues.
- Scam keyword detection continues.
- Local data remains accessible.
- Demo Mode remains functional.

Avoid repeated or confusing spoken messages.

---

# PART 11 — ARCHITECTURE AND CODE QUALITY

Use a feature-oriented, modular Flutter architecture.

Recommended structure:

`lib/`
- `app/`
- `core/`
  - `config/`
  - `constants/`
  - `errors/`
  - `localization/`
  - `storage/`
  - `utils/`
  - `theme/`
- `features/`
  - `home/`
  - `medicine/`
  - `scam_check/`
  - `emergency/`
  - `guardian_dashboard/`
  - `setup/`
  - `voice/`
  - `mood/`
  - `spiritual/`
  - `demo/`
- `shared/`
- `main.dart`

For each feature, separate:
- Models.
- Services.
- State management.
- UI components.
- Tests.

Use a simple maintainable state-management approach such as Riverpod.

Backend structure:

`backend/`
- `app/`
  - `api/`
  - `core/`
  - `schemas/`
  - `services/`
  - `providers/`
  - `tests/`
- `requirements.txt`
- `Dockerfile`

Create clean interfaces for:
- Voice providers.
- Storage providers.
- Notification providers.
- Emergency actions.
- AI services.

Keep the application logic independent of Gnani AI.

Use structured logging.

Add appropriate error handling.

Avoid unnecessary abstraction and overengineering.

---

# PART 12 — DESIGN SYSTEM

Create a premium, warm, reassuring and accessible interface.

The product should feel like a caring companion, not a hospital management system.

Use the following palette:

Primary deep teal: #176B67
Secondary soft sage: #DCEBE3
Background warm ivory: #FAF8F2
Surface white: #FFFFFF
Main text charcoal: #263238
Success: #397A55
Warning: #D69B32
Emergency: #C74747

Requirements:

- Material 3.
- Large fonts.
- High contrast.
- Large buttons.
- Accessible spacing.
- Clear icons.
- Consistent visual hierarchy.
- Telugu and Hindi font rendering.
- Screen reader labels.
- Responsive layouts.
- Simple animations only where useful.

Do not create cluttered dashboards or complicated navigation.

Use a consistent theme system.

---

# PART 13 — DATABASE AND DATA MODEL

Hive should be the initial local database.

Implement appropriate models for:

- ElderProfile.
- GuardianContact.
- Medicine.
- MedicineSchedule.
- MedicineEvent.
- MoodEvent.
- ScamEvent.
- EmergencyEvent.
- VoiceInteraction.
- ActivityLog.
- AppSettings.

Add model serialization and storage repositories.

Data must survive application restarts.

Use timestamps consistently.

Implement event history and daily summaries from actual persisted records.

Design repository interfaces so a cloud database can be added later without rewriting business logic.

Do not make Supabase, Neon or another cloud database mandatory for the hackathon prototype.

---

# PART 14 — DOCKER AND HACKATHON EXECUTION REQUIREMENTS

This section is NON-NEGOTIABLE.

The evaluators must be able to start the project without secret keys.

Provide:

- `docker-compose.yml`.
- `.env.example`.
- Dockerfile for the backend.
- A Docker-compatible Flutter Web demonstration build.
- A documented Android build process.

Docker Compose must expose the actual Flutter Web application on a documented port, preferably 3000.

The exposed port must show the actual Aasha Saathi application, not an Nginx welcome page or default server page.

The Flutter Web demonstration must include the core demo workflows.

The Android application remains the primary product.

Do not pretend that Flutter Web supports every native Android feature. Clearly document which features are Android-only and which are demonstrated through the web build.

The project must start without a `.env` file.

The absence of Gnani credentials must not prevent startup.

The application should display a clear Demo Mode status when external credentials are missing.

Provide exact commands such as:

`docker compose up --build`

For Android, document the Flutter SDK requirements and commands to install and run the application.

Ensure Docker services have health checks where appropriate.

Use persistent storage for backend data if needed.

---

# PART 15 — TESTING AND ACCEPTANCE CRITERIA

Write actual tests.

At minimum:

- Localization tests.
- Intent classification tests.
- Mixed-language keyword tests.
- Medicine reminder tests.
- Medicine confirmation tests.
- Missed reminder tests.
- Scam detection tests.
- Emergency detection tests.
- Confirmation and countdown tests.
- Demo provider tests.
- Hive persistence tests.
- Backend provider tests.
- API failure fallback tests.
- Dashboard data tests.

Create a deterministic end-to-end Demo Mode test.

The following sequence MUST complete in under three minutes:

1. Start the application.
2. Greet Aasha.
3. Receive a response in the selected language.
4. Trigger a medicine reminder.
5. Confirm a medicine was taken.
6. Inject a suspicious message.
7. Receive a localized scam warning.
8. Trigger an emergency phrase.
9. Confirm the emergency.
10. Observe the five-second countdown.
11. Simulate the emergency call.
12. Simulate notifications to both guardians.
13. Open the Guardian Dashboard.
14. Verify the medicine, scam and emergency events are visible.

The test must use the actual application business logic.

Include a documented demo sequence with timestamps.

Never claim tests passed unless they were executed.

---

# PART 16 — DOCUMENTATION

Include these files.

`README.md`
- Project overview.
- Features.
- Architecture summary.
- Prerequisites.
- Installation.
- Configuration.
- Docker startup.
- Android execution.
- Demo instructions.
- Troubleshooting.
- Known limitations.
- Assumptions.

`docs/ORIGINAL_PROJECT_BRIEF.md`
- Complete original problem statement.
- Original solution description.
- Original impact statement.
- Target users.
- Original requirements.
- Hackathon requirements.

Preserve the meaning and important details of all supplied source information.

`docs/ARCHITECTURE.md`
- System architecture.
- Component architecture.
- Data flow.
- Voice flow.
- Emergency flow.
- Deployment architecture.

`docs/DATABASE_SCHEMA.md`
- Models.
- Fields.
- Relationships.
- Storage decisions.

`docs/API_REFERENCE.md`
- Endpoints.
- Request examples.
- Response examples.
- Errors.

`docs/TECH_STACK.md`
- Every technology.
- Why it was selected.
- Licensing.
- Free-tier limitations.
- Alternatives.

`docs/PRIVACY_AND_SAFETY.md`
- Data collected.
- Data stored.
- Permissions.
- Consent.
- Security.
- Emergency limitations.

`docs/TESTING.md`
- Test cases.
- Execution instructions.
- Results.

`docs/DEVELOPMENT_STATUS.md`
- Completed.
- Pending.
- Partially implemented.
- Blocked.
- Testing status.

`docs/ROADMAP.md`
- Prototype.
- Hackathon submission.
- Finale development.
- Future production version.

`docs/MASTER_DEVELOPMENT_PROMPT.md`
- Complete reusable instructions for future AI coding agents.

---

# PART 17 — PITCH DECK

Generate an editable PowerPoint and final PDF.

Use a professional, minimal presentation style.

Include:

1. Title and project introduction.
2. The problem.
3. Target users and market context.
4. Why voice-first interaction matters.
5. Proposed solution.
6. Product workflow.
7. Main features.
8. Architecture and technology stack.
9. Dependencies and fallback mechanisms.
10. Privacy and safety.
11. Expected impact and measurement.
12. Three-month pilot.
13. First-user acquisition.
14. Growth and launch plan.
15. Future roadmap.

Use actual project information.

Distinguish market estimates, assumptions and pilot targets.

Write important points as selectable text, not just text embedded in pictures.

The PDF must be readable and submission-ready.

---

# PART 18 — DEMO VIDEO SCRIPT

Create:

`docs/DEMO_VIDEO_SCRIPT.md`

The demo must be no longer than three minutes.

Suggested sequence:

0:00–0:20 — Introduce the problem.
0:20–0:40 — Introduce Aasha Saathi.
0:40–1:00 — Greeting and Telugu/Hindi voice interaction.
1:00–1:25 — Medicine reminder and confirmation.
1:25–1:45 — Scam detection.
1:45–2:15 — Emergency detection and simulated alert.
2:15–2:40 — Guardian Dashboard.
2:40–3:00 — Impact and conclusion.

The script must match actual implemented functionality.

Do not show features that do not work.

---

# PART 19 — LAUNCH PLAN

Create a realistic launch plan for the initial 10,000-user ambition.

Include:

- Initial pilot in Telangana.
- Expansion into Andhra Pradesh.
- Later expansion into Maharashtra.
- Elderly community outreach.
- Family and caregiver acquisition.
- Partnerships with NGOs and senior citizen associations.
- Partnerships with local healthcare providers, subject to appropriate agreements.
- User onboarding.
- Language validation.
- Feedback collection.
- Safety testing.
- Three-month pilot milestones.
- Adoption metrics.
- Operational costs and free-tier limitations.
- Future monetization options without compromising elderly users' safety.

Do not assume that 10,000 users can be acquired immediately.

---

# PART 20 — FUTURE DEVELOPMENT MASTER PROMPT

The file `docs/MASTER_DEVELOPMENT_PROMPT.md` must be independently useful.

A future Claude, ChatGPT or Codex agent should be able to receive the ZIP and understand:

- What Aasha Saathi is.
- Why it exists.
- Who it serves.
- Original requirements.
- Current implementation.
- Current architecture.
- Every important source file.
- Technology decisions.
- Provider interfaces.
- Database models.
- Demo functionality.
- Testing instructions.
- Outstanding work.
- Future features.
- Safety and privacy requirements.

It must instruct future agents to preserve working functionality, extend the existing architecture and avoid unnecessary rewrites.

It must include clear implementation priorities.

---

# PART 21 — FINAL ZIP STRUCTURE

Generate a complete, clean ZIP.

Suggested structure:

Aasha-Saathi/
|
|-- README.md
|-- .env.example
|-- .gitignore
|-- docker-compose.yml
|-- Dockerfile
|-- LICENSE
|
|-- android_app/
|   |-- pubspec.yaml
|   |-- lib/
|   |-- assets/
|   |   |-- locales/
|   |   |-- audio/
|   |   |-- images/
|   |   |-- fonts/
|   |-- test/
|   |-- android/
|
|-- backend/
|   |-- Dockerfile
|   |-- requirements.txt
|   |-- app/
|   |-- tests/
|
|-- docs/
|   |-- ORIGINAL_PROJECT_BRIEF.md
|   |-- ARCHITECTURE.md
|   |-- DATABASE_SCHEMA.md
|   |-- API_REFERENCE.md
|   |-- TECH_STACK.md
|   |-- PRIVACY_AND_SAFETY.md
|   |-- TESTING.md
|   |-- DEVELOPMENT_STATUS.md
|   |-- ROADMAP.md
|   |-- MASTER_DEVELOPMENT_PROMPT.md
|   |-- DEMO_VIDEO_SCRIPT.md
|   |-- LAUNCH_PLAN.md
|
|-- diagrams/
|   |-- system_architecture.mmd
|   |-- voice_flow.mmd
|   |-- emergency_flow.mmd
|   |-- data_flow.mmd
|   |-- deployment.mmd
|
|-- presentation/
|   |-- Aasha_Saathi_Pitch_Deck.pptx
|   |-- Aasha_Saathi_Pitch_Deck.pdf
|
|-- scripts/
|   |-- setup.sh
|   |-- setup.bat
|   |-- run_demo.sh
|   |-- verify_project.sh
|
|-- .github/
    |-- workflows/
    |-- ISSUE_TEMPLATE/

You may improve this structure if technically justified.

Do not include generated build caches, unnecessary dependencies, API secrets or large temporary files.

---

# PART 22 — FINAL VERIFICATION

Before creating the final ZIP:

1. Inspect the entire project.
2. Verify the Flutter dependency configuration.
3. Verify backend dependency installation.
4. Run static analysis.
5. Run unit tests.
6. Run integration tests.
7. Run the Demo Mode workflow.
8. Build the Android application if the environment supports it.
9. Build Flutter Web.
10. Start Docker Compose.
11. Open the exposed port and verify the actual application.
12. Verify the application starts without `.env`.
13. Verify the application works without external API credentials.
14. Verify all three languages.
15. Verify persistent storage.
16. Verify all major UI actions.
17. Verify the pitch deck PDF.
18. Verify the documentation.
19. Extract the generated ZIP into a clean directory and inspect its contents.

Fix errors wherever possible.

If a test cannot be executed because of missing hardware, unavailable credentials or environment restrictions, document it honestly.

Never fabricate test results.

Never claim the application is production-ready.

---

# FINAL INSTRUCTIONS

Your final output must include:

1. `Aasha-Saathi.zip` — complete project.
2. Pitch deck PDF.
3. Editable pitch deck PPTX.
4. Master development prompt.
5. README with exact startup instructions.
6. Testing and verification report.

The ZIP must contain all source code and documentation required for further development.

Do not return only a folder structure, architecture diagram, code snippets or implementation plan.

Actually create the project files, build the application, test it, fix issues and generate the ZIP.

If you have access to a terminal and file-generation tools, use them to create and verify the actual deliverables.

If some implementation is blocked, deliver the working portion and document precisely what is blocked rather than pretending it is complete.

**MOST IMPORTANT: A small working Aasha Saathi prototype with a reliable voice-to-action workflow is better than a large application full of non-functional features.**

Begin implementation immediately. Do not ask me questions.
````
