# Architecture
One container serves the web app and a small voice proxy. All decisions (intent, scam, emergency) run on the device with transparent rules; no LLM is used.

| Component | File | Role |
|---|---|---|
| Controller | `web/js/core/controller.js` | State machine and the single input pipeline; timers and I/O are injected for testing |
| Understanding | `web/js/core/nlu.js` | Normalisation, cross-language keywords, mood, confidence bands |
| Scam rules | `web/js/core/scam.js` | Risk, reasons, redaction |
| Storage | `web/js/core/store.js` | Repository and daily summary; replace for a cloud database |
| Setup | `web/js/core/setup.js` | Validation and labelled sample data |
| Voice | `web/js/voice/providers.js` | Local, Gnani, Demo providers and fallback router (3 s limit, retry after 60 s) |
| UI | `web/js/ui/*`, `web/js/main.js` | Five screens, setup overlay, demo panel, browser adapters |
| Offline | `web/sw.js` | Network-first with cached fallback |
| Backend | `backend/app/{main,gnani,config}.py` | Static hosting, `/api`, Gnani client |

Notification and emergency actions are behind the controller's `io.notify` and `notifyGuardians` / `sendAlert`; a real integration replaces these, only after consent and escalation testing.
States: idle, awaitMood, offer, chat, another, menu, confirm, reminder, awaitScam, emergencyAsk, countdown.

## System
```mermaid
flowchart LR
  E[Elder] --> UI[Web app: 5 screens]
  UI --> R[VoiceRouter]
  R --> D[Device speech]
  R --> M[Demo provider]
  R --> G[Gnani provider] --> API[FastAPI /api] --> V[(Gnani Vachana API)]
  UI --> C[Controller] --> N[Keyword and scam rules]
  C --> S[(Store: localStorage)] --> DB[Guardian dashboard]
```

## Voice flow
```mermaid
flowchart TD
  I[Speech / injected / shared text] --> SH{Shared or pasted?}
  SH -- yes --> SC[Scan only]
  SH -- no --> EM{Danger phrase?}
  EM -- yes --> Q[Emergency question]
  EM -- no --> CF{Confidence}
  CF -- "below 0.50" --> RP[Repeat, then 1-2-3 menu]
  CF -- "0.50 to 0.75" --> CN[Confirm yes/no]
  CF -- "above 0.75 or no score" --> IN[Intent]
  CN -- yes --> IN
  IN --> ACT[Act, store, speak, caption]
```

## Emergency flow
```mermaid
stateDiagram-v2
  [*] --> Ask: danger phrase
  Ask --> Cancelled: clear "no" or No button
  Ask --> Countdown: yes, unclear, or 10 s silence
  Countdown --> Cancelled: Cancel button or "no"
  Countdown --> Simulated: 5 s elapsed
  Simulated --> [*]: log call and 2 alerts
```

## Data flow
```mermaid
flowchart LR
  A[Audio] -->|device recogniser| BV[Browser vendor service]
  A -->|only if key set| BE[Backend, not saved] --> GN[Gnani]
  BV --> T[Transcript]
  GN --> T
  T --> P[Digits redacted] --> LS[(This device only)]
```

## Deployment
```mermaid
flowchart LR
  U[Browser] -->|port 3000| C[Container: uvicorn + FastAPI + static web]
  C -.->|optional, HTTPS| G[api.vachana.ai]
```
