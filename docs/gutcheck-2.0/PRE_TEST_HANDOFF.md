# GutCheck 2.0 — pre-test handoff

> See the [local validation record](VALIDATION.md) for completed simulator checks. This earlier checklist remains useful for reproducing scenarios and tracking outstanding device and release work.

## Status

Feature consolidation on `gutcheck-2.0`; not a certified build or release candidate. Freeze major features until Xcode compilation and the first complete test cycle. Keep main unchanged.

## Intended scope

- Local food/ingredient and medication journal, independent digestive symptoms, bowel records, explicit daily discomfort and trends.
- Descriptive food, compound, portion, preparation and medication observations, condition context and nutrient-data coverage. Missing data never means tolerance, zero intake or a diagnosis.
- Known restriction review, ingredient alternatives and user-chosen dietary adjustments; no meal planning, recipes, shopping lists, sleep/stress/fitness tracking or weight coaching.
- Selectable healthcare report categories, date range, optional notes, authentication, PDF/CSV/JSON/summary exports.
- Optional Gus encouragement, accessibility and appearance support.
- StoreKit infrastructure, disabled until product configuration is approved. No paid gate or advertising at this stage. Free with limited sponsored cards and ad-free Plus is the approved future direction.

## First build

1. Fetch and check out `gutcheck-2.0` on the Mac. Preserve any uncommitted local work.
2. Confirm Xcode 27 and iOS 27 SDK/simulator availability with `xcodebuild -version` and `xcodebuild -showsdks`.
3. Open `GutCheck/GutCheck.xcodeproj`. Set up local credentials if needed; keep API keys/signing credentials out of Git.
4. Select GutCheck and an iOS 27 simulator, compile and correct actual compiler/linker errors before additional feature work.
5. Run the full unit test target, then UI tests. Update old expectations that intentionally described removed risk predictions; investigate failures rather than suppressing them.
6. Use synthetic data on a fresh install and test migration separately with a disposable copy. Do not experiment on irreplaceable health records.
7. Exercise camera, barcode, microphone, Health permissions and device-specific authentication on supported physical hardware.

Portable command: `bash scripts/test-core-models.sh`.

## Essential manual checks

- Create, edit, delete and reopen entries; verify time zones, dates, explicit zeros, unknown quantities and missing check-ins.
- Log several foods and medication doses; ensure prescriptions are not displayed as recorded doses. Test unknown amounts and incomplete nutrient values.
- Verify food/compound associations include only eligible recorded meal windows and show denominators and overlapping windows. No predicted safety, causality or tolerance claims.
- Check known restrictions, alternative ingredient caveats and dairy/wheat-related nutrient context. No new menu planning.
- Verify older risk records remain readable without presenting their scores as clinically validated; check legacy routes, notifications and debug paths for conflicting language.
- Verify report category toggles, dates, optional current profile context and adjustment observations, authentication/cancel/share, privacy defaults, long multipage PDFs, CSV formula protection, JSON and summary. Confirm omitted categories and notes are actually absent in every format. User-supplied food/medication names may still identify a person.
- Review local deletion, cached data, system search, Health/Reminders, notification contents and device backup behavior. External copies cannot be erased by local deletion.
- Exercise offline/error/empty states, permission denial and approved synthetic USDA/Open Food Facts/DailyMed requests only; unconfigured Release builds must block these providers. DailyMed references are not exhaustive interaction screening.
- Check light/dark mode, Dynamic Type, VoiceOver, Reduce Motion, Gus optionality, navigation, launch and persistence.
- Verify purchase UI is hidden and core features are not locked while subscription configuration is disabled.

## Historical standalone checks (see VALIDATION.md for evidence standard)

Historical notes report that WellnessJournal, DigestiveTrendSummary and HealthcareReport model sources were compiled together with Swift 6.2.1 in Swift 5 language mode. The smoke assertions passed for daily deduplication, explicit zero vs missing ratings, future exclusion, duplicate symptom events, CSV formula-prefix/quote handling, report JSON round trip and omission of nil notes. An initial type-checker failure in the trend calculation was fixed. This is not validation of SwiftUI, UIKit PDF pagination, actual export data collection, encryption, persistence, StoreKit or the app as a whole.

## Release gates (not prerequisites to the initial simulator build)

- Complete iOS compile, unit/UI regression, device validation and migration testing.
- Review medical interpretation, reference coverage and privacy/data handling before public distribution. No claim of clinical validation.
- Verify external service configuration, support contact, privacy policy and App Store disclosures.
- Configure approved subscription product identifiers, benefits, pricing and terms; then exercise StoreKit sandbox/restore/expiration/refund and entitlement paths. Leave subscriptions and ads disabled until these checks pass; follow ADVERTISING_PLAN.md.
- Finalize screenshots, accessibility review, signing and TestFlight/App Store submission only after verification.

## Draft store description (not published)

GutCheck helps you keep a record of meals, ingredients, digestive symptoms, bowel movements and medications in one journal. Explore patterns in your recorded history, review nutritional information and possible ingredient associations, and prepare selected observations to discuss with a healthcare professional. GutCheck is designed around local journal storage and optional sharing. It does not diagnose digestive conditions or determine whether a food or medication is safe for you.

## Final pre-test cleanup

- Legacy meal risk badges, meal suggestions, background predictions and calendar trigger coloring are disabled in the normal experience; older implementation and stored snapshots remain for compatibility and regression review.
- Local erase now clears derived analysis caches and requests removal of Spotlight items. Verify completion, reminder behavior and external copies on-device.
- Local test entrypoint: `bash scripts/test-ios.sh` checks the Mac SDK and local credentials and lists available simulators. Run `bash scripts/test-ios.sh SIMULATOR_UDID` with a disposable iOS 27+ iPhone simulator to build and run the unit tests with isolated DerivedData and a result bundle. It does not erase the simulator, overwrite credentials, or upload logs. The iOS invocation has not been executed in this environment.
- GitHub Actions run [767](https://github.com/eyeMNaughtReal/GutCheck/actions/runs/50112647624) at commit `932233f`: portable core-model checks passed; mandatory iOS 27 SDK gate failed, so the iOS compile and unit-test steps were skipped. Subsequent cleanup commits are not yet iOS-validated.

Current CI evidence and all remaining gates: [CURRENT_STATUS.md](CURRENT_STATUS.md) and [VALIDATION.md](VALIDATION.md).

Use [FIRST_TEST_SESSION.md](FIRST_TEST_SESSION.md) for the ordered first-pass acceptance tests, controlled fictional examples and failure reporting. Record actual outcomes rather than marking items passed from source inspection.

After baseline tests pass, use [COMMERCIAL_QA.md](COMMERCIAL_QA.md) for later commercial and offline regression. Review [API_OFFLINE_AUDIT.md](API_OFFLINE_AUDIT.md) for high-priority nutrition and request handling issues; provider access remains disabled for unconfigured Release. See [FEATURE_ENTITLEMENTS.md](FEATURE_ENTITLEMENTS.md) for proposed entitlement rules. No runtime feature changes were made by these documents.
