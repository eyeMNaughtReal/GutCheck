# GutCheck 2.0 — First test session and acceptance criteria

> See the [local validation record](VALIDATION.md) for completed simulator checks. This earlier checklist remains useful for reproducing scenarios and tracking outstanding device and release work.

Prepared December 17, 2026. All cases below are pending. This is a manual acceptance-test worksheet, not a test report. Use fictional records, a disposable simulator and the current development branch; do not erase an existing real journal. No paid Apple Developer membership is needed for the simulator test session.

## 1. Setup and evidence
- Record commit SHA, Xcode version, simulator SDK/runtime, simulator/device model and OS, test date/time zone, and actual outcome. Preserve any uncommitted changes and local Secrets.swift. Do not commit credentials, logs containing personal information, or real journal screenshots.
- From repository root: `git status`, `git fetch origin`, then check out gutcheck-2.0 when safe. Review incoming changes before updating; do not reset or overwrite local work.
- `bash scripts/test-ios.sh` lists compatible simulator devices after prerequisites and portable checks. `bash scripts/test-ios.sh SIMULATOR_UDID` runs the configured unit test target; it does not run UI tests or erase devices. Open GutCheck/GutCheck.xcodeproj to launch manually and run UI tests separately.
- Stop at compilation/linker errors or blank-screen launch. Save the first underlying error and sanitized stack trace. Do not change deployment target or delete the real data store to force a successful launch.

## 2. First-pass acceptance tests

| ID | Action | Expected behavior |
| --- | --- | --- |
| LAUNCH-01 | Fresh simulator, launch, complete or skip walkthrough; decline optional permissions | No blank screen/crash; manual journal available, no forced subscription or account |
| NAV-01 | Visit Today, Journal, Log, Insights, Nutrition; open and close Settings and entry sheets | Every destination reachable, dismissible, no dead ends |
| LOG-01 | Add manual meal with known ingredient and unknown nutrient, save, edit, reopen | Correct date and data; unknown remains unknown; one entry after edit |
| LOG-02 | Add independent symptom, then separate bowel entry | Two distinct records, correct time and type; no duplicate on reopening |
| LOG-03 | List fictional medication, then record separate dose | Listing alone is not a dose; unknown dose amount supported where intended |
| DATA-01 | Relaunch with saved fictional records | Records persist; no duplication or loss |
| OFFLINE-01 | Turn off network; decline optional lookup consent | Manual logging still works; no crash or unapproved request |
| PRIV-01 | Inspect lookup permission screen in unconfigured Release | All providers unavailable; consent alone cannot activate them |
| PAY-01 | Inspect subscription settings in unconfigured development build | No live charge, feature lock or ad |
| EXPORT-01 | Select limited categories and dates; omit notes; cancel authentication | No report shared or exposed following cancellation |
| EXPORT-02 | On supported test environment, authorize export and review every output format | Selected categories only, correct dates, no private-note canary when omitted |
| ERASE-01 | Separate disposable fixture only: cancel erase then confirm erase | Cancel preserves records; confirm clears local records or reports failure; external copies not promised deleted |
| A11Y-01 | Repeat manual meal and symptom logging with VoiceOver and largest accessibility text | Controls understandable and reachable; no clipped essential text or inaccessible save |
| A11Y-02 | Light/dark, Reduce Motion, color differentiation and Voice Control | No essential meaning conveyed only by color; no required animation; common actions reachable |
| DEVICE-01 | Compatible physical device later: permissions, camera/barcode/voice, Apple Health, owner authentication | Clear fallback on denial/unavailability; actual permissions and data writes match policy |

## 3. Controlled analytical fixtures (synthetic, not eating instructions)

Enter dates relative to a chosen observation end T (use a fixed local time zone, avoid midnight/DST transitions for first pass). Test cases independently with isolated fictional records; do not consume any foods or take medications to test. Food names are fictional labels, so they need not match the compound catalog. If a screen offers a different observation window or report scope, select the intended window first and record it.

### FOOD-01 — Completed windows and denominators
For a selected 2–8 hour inclusive meal observation window, choose T at noon on a chosen day.
| Synthetic meal | Relative to T | Food label |
| --- | --- | --- |
| A | 72 hours before | Fixture cereal |
| B | 48 hours before | Fixture cereal |
| C | 24 hours before | Fixture cereal |
| D | 4 hours before | Fixture cereal |

Record independent timed symptom 4 hours after A; record no symptom after B; record symptom 9 hours after C. Use no other records. Expected: 3 eligible meals, 1 with a report, 2 without a recorded report, 0 overlapping meal windows. D excluded because its window is incomplete. C's report falls outside its window. Do not label the other two meals safe or tolerated. If the UI filters the list by minimum evidence, record that separately; underlying counts remain the expected calculator result.

### FOOD-02 — Inclusive boundaries and duplicate labels
In a new fixture, one eligible meal has the same food label twice (vary casing if possible); record a valid independent symptom exactly 2 hours after the meal. Expect one exposure and one meal with a report, not two. Repeat independently with a report exactly 8 hours after the meal, then 1 minute outside the interval. Expect inclusion at endpoints and exclusion outside. UI rounding or time precision must be recorded.

### TREND-01 — Missing vs explicit zero
Use an isolated 7-day review with ratings 0 and 6 on two different days, none on the others. Expect two check-ins, one zero day, mean 3, and missing days remain missing. A daily rating alone must not create an independent timed symptom.

### MED-01 — Recorded dose versus prescription
Create fictional Medication A without a dose: expect no completed-dose evidence. Add a recorded dose 24 hours before T and a valid symptom 4 hours after that dose; add a second dose 2 hours before T. Expect one eligible dose and one report, second dose incomplete. This is descriptive, not a drug interaction or advice.

### NUT-01 — Unknown is not zero
Use separate manual food records with an explicitly entered zero and a missing nutrient where input permits. Verify coverage counts only usable values; missing does not become zero. Review seven/thirty completed days and confirm current day excluded. If manual UI cannot express the fixture, record blocked and test with model fixtures rather than editing a real database.

## 4. Defect handling and test record

Priority: P0 data loss, unauthorized disclosure, unsafe claim or unusable launch; P1 broken core logging/navigation, incorrect calculations, privacy or accessibility blocker; P2 nonblocking usability/layout; P3 cosmetic. Do not merge or distribute with unresolved safety, privacy, data-loss or core-flow blockers.

Record each case as NOT RUN / PASS / FAIL / BLOCKED / NOT APPLICABLE (with reason). For failure: test ID, build/commit, device/OS, exact reproduction steps, expected vs actual, sanitized evidence, priority, issue link, retest outcome. Keep personal health data and test output with secrets outside public GitHub.

Next: [pre-test handoff](PRE_TEST_HANDOFF.md), [validation evidence](VALIDATION.md), [accessibility and security matrix](REVIEW_AND_ACCESSIBILITY.md). These cases do not replace clinical, legal, provider, signed archive or physical-device review.
