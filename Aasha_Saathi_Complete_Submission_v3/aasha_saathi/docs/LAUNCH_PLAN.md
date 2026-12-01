# Launch plan

Long-term **target** (not current users): 10,000 elderly users across Telangana, Andhra Pradesh and Maharashtra.

## Users
Elders 65+, especially living alone, with low digital literacy, weak eyesight or limited dexterity; their adult children and caregivers.

## Phases
| Phase | Scope | Exit condition |
|---|---|---|
| 0 Readiness (4–6 weeks) | Device matrix, native-speaker and clinical review, security work | No open safety-critical defects |
| 1 Supervised usability (5–10 families) | One city, demo alerts, observed sessions | Elders complete core tasks with little help |
| 2 Pilot (30–50 families, 3 months) | Telugu first, then Hindi | Measures below, incidents reviewed |
| 3 Regional (AP and Telangana, then Maharashtra) | Add Marathi before broad Maharashtra rollout | Support capacity and reliable alert delivery |

Recruit through families, resident welfare groups and elder-care partners, with consent from the elder. Marathi is **not** supported today.

## Proposed targets and how to measure them (none achieved yet)
| Target | Measurement |
|---|---|
| ≥80% of scheduled doses confirmed taken | taken ÷ scheduled, excluding paused medicines; report app-not-running gaps; self-report, not proof of ingestion |
| ≥90% of flagged scams not acted on | guardian follow-up on each flag; report unanswered follow-ups; also track missed scams |
| Guardian alert ≤30 s after confirmed emergency | needs a production delivery service; server and device receipt times; report percentiles and failures |
| ≥60% of elders engaging on most days after a month | days with an interaction in days 24–30 (4 or more of 7) |
| Loneliness improvement | validated scale such as the UCLA 3-item, week 1 and month 3, with consent; no causal claim without a comparison |
| ≥70% guardians more confident | same short survey before and after; report response rate |

Analytics are not built. A pilot needs consented, minimal event collection.

## Testing strategy
Automated checks in CI, a device matrix with low-cost Android phones, accessibility testing with elders, a labelled multilingual phrase set for emergency, medicine and scam rules with false-positive and false-negative rates, and drills for alert delivery.

## Deployment dependencies
Signing key and store account, hosting, authenticated backend, push/SMS or call provider with consent, provider keys and budgets, privacy notice, support contact.

## Operational risks
| Risk | Response |
|---|---|
| Missed emergency or false reassurance | Say plainly it is not an emergency service; keep 112 visible; clinical review |
| Wrong dose record | Strict confirmation rules, guardian review, no dose advice |
| Scam false negative | Never declare safe; update rules |
| Speech errors | Text and buttons; test local accents |
| Notification delays from battery saving | Device guidance and testing |
| Surveillance concerns | Elder consent and visible sharing controls |
| Alert fatigue | Tunable non-emergency alerts |
| Provider outage or cost | Offline fallback and quotas |

## Next improvements
Authentication and encrypted sync, real alerts with receipts, encryption at rest, per-dose notification cancellation, full verified readings and audio, Marathi and more languages, iOS.
