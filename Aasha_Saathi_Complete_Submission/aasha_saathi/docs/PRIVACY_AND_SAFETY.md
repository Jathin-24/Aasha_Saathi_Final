# Privacy and Safety
- **Voice**: recording only after a user tap; audio is not stored by the app. Device/browser speech engines may send audio to their vendors (platform dependent). If a cloud STT is added, this must be disclosed and consented to.
- **Health data**: medicine names/times and mood notes stay on-device in this prototype. A backend, if used, receives only the chat text sent to the LLM.
- **Guardian access**: local role switch only; production needs authentication and per-guardian consent.
- **Emergency**: prototype **simulates** calls, alerts and location; it never places real calls. Silence is logged as an unconfirmed concern, not consent. Not a substitute for emergency services (112 in India).
- **Scam detection**: keyword rules; will miss novel scams; "safe-looking" is never a guarantee.
- **AI**: may misunderstand; no diagnosis or dosage advice; actions pass a validated whitelist.
- **Retention**: data persists locally until "Reset demo data" or app data is cleared. No retention policy for cloud data exists yet.
- **Demo Mode**: seeded fictional profile; all external actions simulated and labelled.
- **Review needed**: legal/privacy review (India's DPDP Act) before any real-user pilot.
