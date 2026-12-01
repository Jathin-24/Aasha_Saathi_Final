# Privacy and safety

This describes a prototype. It is not a compliance certification. A pilot needs legal review, including India's Digital Personal Data Protection Act, and informed consent from the elder, not only the family.

## Voice
- Recording or recognition starts only after the user taps the microphone. The app does not listen for a wake word.
- The phone or browser speech engine may send audio to its vendor (for example, some browser recognition services). The app cannot control that.
- With Gnani enabled (off by default), up to 15 seconds of audio goes to your proxy and then to Gnani. The app and proxy do not save it. Check Gnani's own retention terms.

## Cloud AI
Off by default and blocked in Demo Mode. When enabled, the sentence and up to six recent turns (which may include replies naming medicines or contacts) go to your proxy and the model provider. Emergency, scam, dose-confirmation and yes/no sentences are decided on the device and not sent for understanding, but they can appear in later history. Gnani speech output sends reply text, which can include medicine names and contacts.

## Health information and storage
Medicine names, dose status, moods and emergency descriptions are sensitive. They are stored on the device in Hive (browser storage on web). **The app does not encrypt them.** Android backup is disabled. Anyone with access to the unlocked device or browser profile can read them.

- Conversation text: not kept unless enabled.
- Scam message text: not kept unless enabled. The optional excerpt masks long numbers, links, e-mail-like IDs and obvious password phrases. It does **not** reliably remove names or addresses. Turning the option off deletes stored excerpts.
- Mood: entries made while sharing is off stay hidden from the guardian view and summaries, even if sharing is turned on later.
- Retention: 7, 30 (default) or 90 days, applied when data is saved. "Erase all data" clears the app's store.
- Damaged records may leave a `.corrupt` backup until data is erased.
- Android reminder notifications use generic wording.

## Guardian access
The role switch is a **local convenience with no password**. Anyone holding the device can open the guardian area, change schedules and read activity. Production needs sign-in, server-side access control, consent, audit logs and a way to withdraw access.

## Emergencies
- No call, SMS, WhatsApp message, push or location is sent. Location is never read. The app requests no phone, SMS or location permission.
- "Guardian alert" means a local record marked simulated.
- Detection is pattern matching. It will miss descriptions and may react to harmless sentences or negations. Silence is recorded as an unconfirmed concern, never as a medical fact.
- Nothing works if the app is closed, the phone is off, or speech is misheard.
- For distress about self-harm, the app shows Tele-MANAS **14416** and 112 and asks the person to contact someone. For possible excess medicine, it says to take no more and phone 112 or 108. Clinicians must review this wording before any pilot.

## Medicines
No dosage field and no dose advice. A repeat confirmation is reported, not recorded twice. Ambiguous confirmations are questioned. A recorded "taken" is the person's statement, not proof.

## Scam detection
Rules flag warning signs. New or reworded scams can pass, and genuine messages can be flagged. Always verify through a number or app you already trust. If money has been lost, India's cyber-fraud helpline is 1930.

## AI limitations
A cloud model can misunderstand or invent. Its output is validated, sensitive free text is dropped and it cannot execute sensitive actions alone. Filters reduce risk but cannot guarantee safe wording. It does not diagnose.

## Demo Mode
Uses a fictional profile and placeholder numbers, disables cloud services and marks external actions as simulated. A normal profile created through setup has Demo Mode off, but **calls and alerts are still simulated**, as the Emergency screen states.

## Before a real pilot
Independent clinical and security review, encryption, authentication, tested real alert delivery with fallbacks, native-speaker review, accessibility testing with elders, and an incident process.
