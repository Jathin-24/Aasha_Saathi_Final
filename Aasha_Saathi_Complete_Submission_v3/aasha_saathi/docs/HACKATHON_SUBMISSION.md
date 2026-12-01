# Hackathon submission

## Problem
Elders living alone face loneliness, missed medicines, scams, hard-to-use English interfaces and difficulty reaching family. Families lack a simple view of daily wellbeing.

## Solution
Aasha Saathi: a large, voice-first Telugu/Hindi/English companion with medicine tracking, readings, scam screening, an emergency practice flow and a guardian dashboard.

## Intended impact
Safety, independence, emotional connection and guardian confidence. Targets and measurement are in the launch plan. No outcome has been achieved or measured.

## Technology
Flutter and Dart (Android and web), Hive, device speech engines, optional Gnani voice and cloud LLM through a FastAPI proxy. Safety actions are validated in Dart.

## Dependencies
`speech_to_text`, `flutter_tts`, `flutter_local_notifications`, `timezone`, `record`, `audioplayers`, `hive_ce`, `hive_ce_flutter`, `http`. Optional: Anthropic API, Gnani Vachana.

## When an API is unavailable
Offline rules continue medicine, scam, emergency, reading and summary flows; device voice is used where supported; typing and buttons always work. Gnani and cloud AI are optional. Live provider integration is untested.

## Demo
`docker compose up --build`, open http://localhost:3000, choose the demo profile and long-press the logo. See DEMO_SCRIPT.

## GitHub checklist
- [ ] Repository is public and includes `.github/`
- [ ] Actions: test, backend, web and android jobs are green
- [ ] `docker compose up --build` works from a fresh clone without keys
- [ ] No `.env`, keys, recordings or real personal data
- [ ] README opens correctly and links work

## Video checklist
- [ ] 3 minutes or less
- [ ] Recorded from the build you submit
- [ ] Demo Mode banner and "simulated" wording visible
- [ ] No real names, numbers or messages
- [ ] Link opens in a private window

## Pitch deck checklist (your own deck)
- [ ] PDF, opens correctly
- [ ] Claims match BUILD_STATUS: no unverified builds, live Gnani/LLM, real alerts or user numbers
- [ ] Impact figures labelled as targets
- [ ] Emergency, scam and privacy limits stated

## Final checklist
Deadline noted for this round: **30 November 2026, 11:59 pm**, single submission. Confirm on the official page.
- [ ] Public GitHub link
- [ ] Docker start without keys verified
- [ ] Demo video link
- [ ] PDF pitch deck
- [ ] Submit once, with time to spare
