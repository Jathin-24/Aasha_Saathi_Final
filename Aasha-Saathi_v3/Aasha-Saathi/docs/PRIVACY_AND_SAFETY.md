# Privacy and safety
**Collected:** elder's name, language, medicines and times, three phone numbers, transcripts, mood words, scam excerpts, event logs, and location only during a simulated emergency (if allowed).
**Stored:** only in this browser. Runs of 4+ digits are masked in transcripts and scam excerpts. Names and other message text are not masked. No audio is saved. The backend does not log transcripts or audio. Text arriving through Share appears once in the page address and may reach the server's access log before the app removes it; a real deployment should switch to a POST share target.
**Leaves the device:** with the device recogniser, audio may go to the browser vendor; with a Gnani key, audio and reply text go to Gnani. Review both providers' retention terms before a pilot.
**Permissions:** microphone (only while listening, with a visible indicator), location (optional), notifications (optional), screen wake lock.
**Consent:** a checkbox at setup (sample data pre-accepts it). A pilot needs informed consent from the elder in their own language, a way to withdraw it, and a review against India's Digital Personal Data Protection Act, 2023 and its rules.
**Security gaps:** no login, no PIN on the dashboard, no encryption at rest, basic rate limit only. Anyone holding the phone can read or delete the data.

## Safety limits
- Not a doctor, diagnostic device or certified emergency service. No real call or message is made. The screen offers a real **112** dial link.
- Keyword matching will miss phrasings and can raise false alarms (for example the word "help"). Negations such as "no chest pain" still get the question, by design.
- If the app is closed, the mic is not tapped, or recognition fails, nothing is detected.
- A "taken" record is the elder's statement, not proof.
- No scam detector catches everything; the app never says a message is safe.
- Real escalation needs a verified integration, consent, a tested policy and a human fallback.
