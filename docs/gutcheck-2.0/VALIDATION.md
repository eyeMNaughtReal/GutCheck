# GutCheck 2.0 validation gate

## Local development snapshot · 7e69f2a

The [2.0 changes](https://github.com/eyeMNaughtReal/GutCheck/commit/7e69f2a) were exercised locally with Xcode 27.3 during development. This snapshot records local evidence separately from the older hosted workflow results below.

| Check | Observed result |
| --- | --- |
| iOS unit tests | 384 passed across 47 suites |
| Demo navigation | Five checks passed for bowel cancellation, symptom validation, manual food, water drafts and weekly reports |
| Visual walkthrough | The five tabs and selected detail screens were reviewed in light appearance at standard text size using fictional data on an iPhone 18 Pro simulator. |

Use the [demo guide](DEMO_JOURNAL.md) to repeat the manual paths. The automated demo navigation run targeted the isolated demo bundle. Running the unit-test script alone does not repeat it.

Repeat large-text, contrast and dark appearance checks after layout changes. Physical VoiceOver, hardware permissions, upgrade and migration safety, signed archives and live integrations still require separate evidence.

## Historical source review before local Xcode validation

Prior standalone compiler claims in this document are historical notes, not independently confirmed execution records unless reproduced or supported by actual CI logs. Do not count them as verified release tests. This supersedes earlier unsupported claims of exact-file standalone compilation; the verified evidence below is the basis for the current handoff.

- GitHub Actions run [50123453030](https://github.com/eyeMNaughtReal/GutCheck/actions/runs/50123453030), commit 11592f90db836f8d08913a2b03cc0479f954a8be: portable model smoke checks succeeded; required iOS 27 SDK gate failed; full build and unit tests skipped. Verified job 154551437507 step results through GitHub.
- Independently executed Swift 6.2.1 on Linux with the exact committed ExternalLookupConsent.swift and LookupConsentSmokeTests.swift (git hash-object 7645c1574ebe799901098bd575bc08c8d9d8bfe7 and 90447199648549a35e9657787dfbfdd149d173ee). Compile and run succeeded: default denial, independent choices, individual revocation, revoke-all.
- No Xcode or Apple SDK available in the local audit environment. Direct repository clone unavailable; source files inspected through GitHub. No full checkout syntax or type check, iOS compile, UI, archive, device or migration validation was performed here.
- Privacy source preflight is now wired into local test-ios.sh and CI before the SDK gate. See the latest independently checked CI evidence at the end of this document. Passing this script is not privacy certification.
- Export erasure-generation checks now invalidate pending reports even when the local owner identifier is stable. Test erase during authentication, collection and share presentation, and cancellation. Already-shared copies cannot be recalled.
- Project inspection confirms iOS 27 deployment target, Swift 5 language mode and no configured subscription keys in the checked project/Info.plist. Verify compiled Release entitlements, debug-feature exclusion, privacy manifest resource inclusion, HealthKit signing, and disabled subscriptions in the actual archive. No name or bundle ID change.

Stop new major feature additions until the first Xcode build. Use synthetic data and a disposable simulator, and retain the existing real journal and local Secrets.swift.

---

Work remains isolated on `gutcheck-2.0`. Do not merge into main, ship to TestFlight, downgrade the deployment target, or use a production health-data store for validation before completing this gate.

## Historical verification notes (not current independent evidence)

- Read back the unified Journal and independent tab navigation paths from the branch.
- Compiled the exact committed Foundation-only adjustment model (blob `1c70e84e82d8b4f2cd686bb78cecea90ee044d32`) with Swift 6.2.1 on Linux in Swift 5 language mode. Smoke checks passed for explicit follow-up start, missing ratings versus a reported zero, same-day replacement, stopping, and Codable round-trip. The initial exclusivity compiler error was corrected in commit `7cb498e`.
- Compiled the exact committed portion and preparation calculators (blobs `8fcfe441bbf7c6ab56b8a2868c584630fa13ee94` and `3480fca9abcad7da7ea6154907f120ce00e46782`) with small fixture models on Linux. Smoke checks passed for median groups, duplicate records, missing weights, explicit preparation methods and minimum sample counts. These were isolated logic checks, not the complete Xcode test suite.
- Hosted GitHub run 50074698790 stopped at the required iOS 27 SDK gate before build. CI now also selects a compatible simulator and runs the unit-test target when the SDK becomes available (`f5d6b5e`).

- Compiled exact committed MedicationAmount (blob `24a9609c07297d51e156df042a0bace5bcb0b221`) and MedicationLabelReview (blob `78a005c716d0d3691070ecee56c8fb0d8fb892cd`) with Swift 6.2.1 on Linux in Swift 5 language mode. Assertions passed for fractional dose formatting, locale-aware decimal round trips, invalid and nonfinite input, literal phrase matching, deduplication and word boundaries. New Xcode regression tests are written but not executed.

- Compiled WellnessJournal.swift (Git blob `db3dfb2b7c17ac60e7789cb89c708e3f9e4fef8e`, verified with git hash-object) using Swift 6.2.1 on Linux in Swift 5 mode. Standalone assertions passed for independent symptom entry, editing by identity, invalid ratings, missing vs explicit zero check-ins, same-day replacement, next-day separation and Codable round-trip. This does not exercise iOS encryption or UI.

## Mac validation

1. Check that your working tree is clean or preserve existing work separately. Fetch the branch and switch to it only when safe. Do not discard uncommitted changes or replace an existing Secrets.swift.
2. Select Xcode 27 or newer with the iOS 27+ SDK and simulator runtime. From the repository root:

```sh
xcodebuild -version
xcodebuild -showsdks
xcodebuild -project GutCheck/GutCheck.xcodeproj -scheme GutCheck -showdestinations
```

3. Open GutCheck/GutCheck.xcodeproj, select the GutCheck scheme and an iOS 27+ iPhone simulator. Build (Command-B), then run unit tests (Command-U, or use the command below to isolate the unit-test target). Replace SIMULATOR_UDID with a real available simulator identifier from the destination list.

```sh
xcodebuild test -project GutCheck/GutCheck.xcodeproj -scheme GutCheck \
  -destination 'platform=iOS Simulator,id=SIMULATOR_UDID' \
  -only-testing:GutCheckTests -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

4. Resolve compile and test failures before new major features. Use fictional fixtures for sensitive data. Test iPhone-only features such as camera, on-device model availability, HealthKit and haptics on a supported physical device after simulator validation.

- Standalone Swift smoke checks for the committed SymptomObservation helper: duplicate timestamps, independent symptom inclusion, invalid ratings, normal bowel events, boundary inclusion, empty windows and preset hour-to-second conversion. Fixture bowel model used; not an iOS integration test.

## Manual regression checklist

- Verify the Nutrition observation picker recalculates food, molecular, portion, preparation and medication meal context consistently; 0–2, 2–8 and 8–24 hour windows include both endpoints, so do not combine counts as disjoint intervals. Daily check-ins must not become timed events. Unreadable wellness records must display partial coverage. Existing legacy scores and post-dose eight-hour observations retain their separate windows.

- Independent symptoms and Today check-in: log nausea/reflux without a bowel movement, confirm 1–10 symptom severity and 0–10 explicit daily discomfort, save, edit and delete from Journal, confirm same-day replacement, date filtering, chronological ordering, empty/error states and refresh. Test timezone changes, midnight, Dynamic Type and VoiceOver. Do not infer a symptom-free day from missing entries.
- Private storage: verify old encrypted files still decrypt, atomic writes, handling of locked/unavailable Keychain, failed key persistence, corrupt files, and delete-all across the new journal. Do not test destructive recovery on real user data. Review encryption-key retry behavior and backup compatibility.

- DailyMed reference: confirm no network requests on opening the screen; submit a fictional/public generic drug name; verify candidate titles, dates, pagination, error/offline states, no automatic product selection, and official label links. Verify request parameters contain only the user-entered query and pagination, redirects are rejected, and no personal journal data is included. Search results are not interaction screening. Verify selected-product XML retrieval checks the set ID and version against the search result. Only complete simple narrative sections are displayed inline; tables, nested sections, duplicate sections and unsupported markup must fall back to the full label. A missing section is not evidence of absence. Test DailyMedSectionTests, including malformed XML and DTD rejection. Run DailyMedReferenceTests and test the real endpoint on a supported device. Validate clinical pharmacology navigation, local phrase search (including negation, punctuation and no-match wording), and full-label fallback. No local review term is included in network requests. Verify label access before product confirmation is available for checking identity; inline sections require explicit confirmation.

- First-use tour: fresh and upgrading installation, Skip, Back, Continue, final completion, replay from Settings, deferred presentation after a launch sheet, dark mode, Dynamic Type and Reduce Motion. Confirm that declining the tour never blocks access or requests permissions.
- Contextual tips: Today, Journal, Log, Insights, Nutrition and dose form; verify dismissal persists across app launches, Settings resets the six tips, and no blank row is left behind.
- Medication: confirm listed versus actual dose separation, unknown amount, decimal precision, selection changes, reminder routing, dose history and journal refresh. Verify past dose records are not changed.
- Medication observations: completed eight-hour post-dose windows, duplicate IDs, overlapping meal and dose windows, prior-24-hour meal comparison, missing dose records, minimum three meals in each comparison group and isolated dose-repository errors. Verify compound-specific comparisons use only matching meals and require three meals per group. Review medication-specific local observations alongside an explicitly selected label. No drug interaction or treatment recommendation claims.

- Today: greeting, Gus visibility, Reduce Motion, Dynamic Type, dark mode, day selection, quick logging.
- Journal: chronological meals, symptom entries and recorded doses; filters, date changes, editing/deletion and refresh.
- Log: manual, photo, voice and barcode pathways; meal and symptom forms; medication access.
- Nutrition: food profile add/delete and reload; unreadable profile must not silently permit suggestions; nonblocking meal warnings; alternatives filtered by additional recorded restrictions.
- Molecular associations: correct icon, source ingredients, completed time windows, other compounds and pairwise comparison wording; missing reports/ingredient matches not treated as tolerance or absence.
- Portions: recorded weights, missing weights, minimum comparison counts, no safe serving claims.
- Preparation: optional picker, persistence, editing, older JSON decoding and correct comparison counts.
- Adjustment journal: encrypted reload, seven-day baseline, explicit confirmation of actual follow-up start, missing versus zero ratings, repeated same-day rating, stop and retained history.
- Existing data: upgrade a disposable pre-2.0 simulator store, verify old meals and symptoms remain accessible, delete-all-private-data clears new encrypted records. Do not reset a real user store.
- Exports, HealthKit, settings, privacy, accessibility, performance and legacy risk language still require end-to-end review.

## Not yet verified or completed

Full iOS compilation, UI/physical-device testing, encrypted storage and upgrade testing, comprehensive regression suite, end-to-end verification of independent symptom logging, symptom analysis, reaction-window selection, descriptive medication context, report category coverage and privacy, legacy route review, clinical safety review, and commercial release readiness. Comprehensive verified drug-interaction screening is not implemented or claimed. The compact molecular icons are schematic, not validated atomic coordinates; no separate molecular viewer is planned.

## Historical compound and condition checks
- Read back catalog and icon switch: 18 unique catalog IDs, 18 corresponding icon cases, no missing or extra IDs. New regression cases cover separate protein families, multiple carbohydrate candidates, exact matching and unique catalog identities. Verify rendering, contrast and accessibility on iOS; review scientific references and schematic fidelity before release.
- Exact committed DigestiveConditionProfile.swift blob 342b0b3a6ce7e47cfa9d451f85a8427b73c02adc compiled using Swift 6.2.1 in Swift 5 mode with a fixture symptom enum. Standalone assertions passed for identity, status changes, removal, Codable round-trip, reference URL scheme and symptom context.
- Verify Nutrition → My digestive conditions: explicit condition/status selection, update and remove, multiple coexisting conditions, no auto-diagnosis or added restrictions, unreadable profile and independent symptom-history failure, preservation of previously saved data, local deletion and privacy. Confirm selected symptom counts are not diagnostic criteria and condition information is not automatically transmitted.

## Historical nutrient intake notes
- Exact committed NutrientIntakeEvidence.swift blob `4d8b2e1d941c83a2c6dc5c4431047f9b0448ed08` verified using git hash-object and compiled with Swift 6.2.1 in Swift 5 mode using fixture FoodItem, NutritionInfo and Meal models. Standalone assertions passed for explicit zero vs missing, gram/milligram/microgram conversion, ambiguous text rejection, conflicting sodium, duplicate meal IDs and item/day coverage. New Xcode tests are written, not executed.
- Verify Nutrition → Recorded nutrient intake 7/30-day period switching, excluding today, missing records, genuine zeroes, partial nutrient coverage and all-nutrients toggle. Verify meal and calendar totals, selenium and vitamin microgram labels, legacy sodium and comma-formatted values; do not silently rewrite historical data. Confirm recorded averages are not represented as complete dietary intake or deficiency diagnosis. No recipes, meal plans, shopping lists or lifestyle tracking.

## Historical consolidation notes

- Exact committed Foundation-only WellnessJournal, DigestiveTrendSummary and HealthcareReport sources compiled together using Swift 6.2.1 in Swift 5 mode. Verified Git blobs: `db3dfb2b7c17ac60e7789cb89c708e3f9e4fef8e`, `a9be07e2b98daac998b37df379104ef4adcba4f5`, `1ffaec5d810291848c928dfbdf90adaf5d9ff8f3`. Assertions passed for daily deduplication, explicit zero versus missing, future exclusion, duplicate symptom events, CSV formula-prefix and quote handling, JSON round trip and omission of nil notes. Fixed an initial trend type-checker failure in `65e9b1b`.
- Repeat with `bash scripts/test-core-models.sh`. CI runs the portable checks before the mandatory SDK gate. These checks do not establish complete app correctness.
- New report tests and updated dashboard/insights expectations await Xcode execution. Verify actual data selection and privacy independently from CSV serialization; test UIKit PDF pagination and all output formats on iOS.
- Subscription infrastructure is disabled; no paid restrictions or live product IDs configured. Review [pre-test handoff](PRE_TEST_HANDOFF.md) for first-build and release gates.

## Historical pre-test handoff notes

- Recompiled matching committed Foundation-only model blobs and separately recompiled the nutrient calculator with fixture models using Swift 6.2.1. All standalone assertions passed. GitHub Actions run [767](https://github.com/eyeMNaughtReal/GutCheck/actions/runs/50112647624) also passed the portable model step at `932233f` and failed the mandatory SDK gate before iOS compilation.
- Verify calendar entry indicators without legacy trigger overlays, recorded-dose-only dashboard activity, and local erase of private records, caches and Spotlight index. No deletion from Apple Health or exported files is implied.
- Use `bash scripts/test-ios.sh` for preflight and `bash scripts/test-ios.sh SIMULATOR_UDID` to build and run unit tests on a compatible Mac. No destructive simulator operation is included. Full app build remains unverified; the first test cycle is the next milestone.

## Historical provider release approval notes

Compiled exact committed ExternalLookupConsent.swift (742d590ffa1326c43bc9fac2a533bf27ecd2c25e) and LookupConsentSmokeTests.swift (51022a3e906abb810ec00294919f3e74833ba995) using Swift 6.2.1 on Linux with Swift 5 mode, both with and without -D DEBUG. Git hash-object matched both source blobs; both executables completed all assertions. This verifies independent consent and the standalone default-deny build gate, not iOS bundle configuration or transport behavior. Verify Release/TestFlight Info.plist, disabled-provider UI, and all actual network paths. No provider release approval is granted.

## Latest independently checked CI evidence — December 17, 2026

- [Run 50126967181](https://github.com/eyeMNaughtReal/GutCheck/actions/runs/50126967181), job 154563747192: privacy/website source preflight and portable model checks succeeded; mandatory iOS 27 SDK gate failed; iOS build and unit tests skipped.
- [Run 50131828236](https://github.com/eyeMNaughtReal/GutCheck/actions/runs/50131828236), job 154580921085, commit 1479ecd1242e42a826380c78afa08f997b3d35a8 (privacy policy 2.5): same result, verified via job step results. This is evidence for that commit, not later changes.
- Source readback confirms Release entitlements point to GutCheck.entitlements; signed archive still unverified. Current Info.plist has no subscription enablement or approved lookup provider keys. Ads and paid feature gates remain plans only. Do not certify current branch from older CI runs.

## Subsequent CI evidence — partnership page preflight

[Run 50137436938](https://github.com/eyeMNaughtReal/GutCheck/actions/runs/50137436938), job 154600644916, commit e7a67783ea90737d696bbec11549111043997ca4: source preflight (including partnership page) and portable model checks passed; mandatory iOS 27 SDK gate failed, so full build and unit tests skipped. Verified job steps. No new iOS validation.

## Commercial documentation CI and opt-in diagnostic

[Run 50143739774](https://github.com/eyeMNaughtReal/GutCheck/actions/runs/50143739774), job 154622674546, commit a6eab6610774f7268310269a646683c21ecf570a: privacy/website source checks and portable smoke checks passed; required iOS 27 SDK gate failed; app build and unit tests skipped. Verified completed job steps. New opt-in scripts/diagnose-nutrition-rounding.py is separate from CI: executed a local copy against copied exact source method bodies with minimal stand-ins (Swift 6.2.1 Linux, Swift 5 mode); three of seven fixtures failed as documented. Full checkout, app compilation and actual saved-food/export behavior remain unverified. See REMEDIATION_BACKLOG.md.
