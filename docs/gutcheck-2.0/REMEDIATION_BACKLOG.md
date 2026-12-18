# Pre-release remediation backlog

> See the [local validation record](VALIDATION.md) for completed simulator checks. This earlier checklist remains useful for reproducing scenarios and tracking outstanding device and release work.

December 17, 2026. Prepared from source audit and standalone Swift parsing reproduction, not an iOS build or production fix. Priority order is proposed. Keep commercial features disabled, no new proprietary runtime implementation on public MIT repository pending owner repository decision and baseline build.

## P1 — nutrient reference basis and serving conversion (NUT-FIX-01)

Source: Services/OpenFoodFactsService.swift, Models/Nutrition/OpenFoodFactsModels.swift, Services/FoodSearchModels.swift. convertToFoodSearchResult uses parseServingSize numeric quantity divided by 100 and assigns the same value to servingWeight even when unit is cup, biscuit or ml. The separate weightInGrams parser rejects some non-mass units but matches an unanchored suffix and accepts bare numeric values. Source also assumes missing product_quantity_unit is grams; review actual provider semantics before treating missing units as mass. The upstream data model supports multiple reference bases; see https://openfoodfacts.github.io/openfoodfacts-server/dev/ref-perl-pod/ProductOpener/Nutrition.html and https://openfoodfacts.github.io/documentation/docs/Product-Opener/schemas/schemas/product/ . Verify the exact API response fields and distinguish per mass, per volume, per serving, and unknown; do not assume the suffix alone proves a mass basis.

### Reproduced source logic
On Linux Swift 6.2.1 in Swift 5 language mode, isolated copies of the two existing parsing methods produced these results. This is not a compiled app or end-to-end nutrition test.

| Input | parseServingSize result | weightInGrams result |
| --- | --- | --- |
| 30 g | 30 g | 30 |
| 1 cup | 1 cup | nil |
| 250 ml | 250 ml | nil |
| 1 biscuit (25 g) | 1 biscuit | nil |
| 12,5 g | 5 g | 12.5 |
| 0 g | 0 g | nil |
| 1/2 cup | 2 cup | 1 |
| 219 | 100 g fallback | 219 |
| 2 oz (56 g) | 2 oz | nil |
| 1 g or 2 g | 1 g | 1 |

The conversion path uses parsed numeric quantity as mass even where the separate parser returns nil. A fictional 400 kcal/100 g product at 25 g should be 100 kcal, whereas multiplier 1/100 gives 4 kcal before any downstream serving re-scaling. Actual saved output requires end-to-end testing. No production records inspected or modified.

### Proposed acceptance criteria
- Represent reference basis and selected quantity explicitly. For verified mass data, scale only with a finite positive gram weight; for verified volume data, scale by volume, without claiming gram weight. Do not convert between bases without source-provided mass/volume relationship.
- Use a single strict parser/validated source metadata, not two conflicting regexes. Honor explicit trustworthy mass in a serving label only if unambiguous; validate decimals, supported units, fractions, zero, negative, ambiguous, huge or malformed quantities. If basis cannot be verified, keep unknown and request user input; no guessed density. For ambiguous bare numbers verify source semantics before using.
- Keep calorie/macro/micronutrient unit conversion and scaling consistent at every boundary (search list, selected portion, assisted entry, edit, persistence, summaries and export). Review fractional calorie rounding: nutritionInfo currently converts calories to Int before scaling; test loss/overflow with invalid values and fractional portions.
- Preserve source ID, reference units, snapshot and selected serving. Existing historical records remain unchanged; explain uncertain historical values instead of silently modifying them. Keep affected online provider disabled until correction and verified distribution approval.
- Synthetic expected tests: 400 kcal/100 g x 25 g = 100; 12.5 g = 50; known 40 kcal/100 mL x 250 mL = 100 with unknown gram mass; unknown cup mass must not produce scaled mass nutrition; 0.2 g sodium/100 g x 25 g = 50 mg; unknown nutrient remains nil, explicit zero remains zero. Test same values through manual selection, photo/voice, local reuse, edit and export. Cases API-07, NUT-01 and new fixture coverage in ServingSizeTests and NutrientUnitConversionTests after baseline.

## Ordered remediation queue

| ID | Priority | Scope / completion evidence |
| --- | --- | --- |
| BUILD-01 | P0 if launch blocked | Xcode iOS 27+ compile, launch and baseline tests on disposable simulator; exact build and failure logs. CI SDK gate remains outstanding. |
| NUT-FIX-01 | P1 | Correct nutrient reference basis; synthetic conversion and full journal/export regression; no affected provider enabled until passed. |
| DATA-01 | P1 | Core offline logging, read/write/erase, migration and report authentication; no data loss or privacy failures; FIRST_TEST_SESSION / OFF / security matrix. |
| LOOKUP-01 | P1 | Distinguish disabled, true empty, offline, throttle and provider failure; preserve partial success; generation guard on cancellation/revoke and erase; mock API-01,04,05,10. |
| LOOKUP-02 | P1 | Assisted terms preview, limit fan-out, preserve manual fallback; verify no raw media or health profile transfer; API-06. |
| REUSE-01 | P2 | Journal-backed recent-food reuse on both tiers; no provider call, new ID, historical provenance and portion scaling; API-11. Elevate if core flow blocked. |
| CACHE-01 | P2 | Bounded in-memory cache/in-flight coalescing; consent generation invalidation; provider-aware limits and backoff; test request counts. No persistent or shared catalog until license review. |
| ENT-01 | P1 commercial blocker | Explicit resolved entitlement vs unknown, ordered refresh and verified transaction lifecycle; all ENT acceptance cases. No ads or gates from empty Boolean alone. |
| GATE-01 | P1 commercial blocker | Central feature authorization; preserve all existing records, basic exports and accessibility; test every alternate route. |
| AD-01 | P1 commercial blocker | Bundled sponsor rotation, display cap, verified Free only, accessible dismiss/report and protected screens; AD acceptance cases; no ad network. |
| RELEASE-01 | P1 release blocker | Exact candidate functional, security, accessibility, regulatory, provider, signed archive and store readiness review. No unresolved P0/P1. |

Dependencies: BUILD-01 first, then core correctness and data durability. Provider work uses synthetic stubs until approved. Commercial implementation after core validation and owner approval of final repository/IP, feature allocation and products. Use [FIRST_TEST_SESSION.md](FIRST_TEST_SESSION.md), [API_OFFLINE_AUDIT.md](API_OFFLINE_AUDIT.md), [FEATURE_ENTITLEMENTS.md](FEATURE_ENTITLEMENTS.md), [COMMERCIAL_QA.md](COMMERCIAL_QA.md). No fix, live API call, actual ad, charge or new deployment in this pass.

## Follow-up diagnostic — fractional calories (December 17, 2026)

FoodSearchModels.nutritionInfo truncates the original Double calories with Int($0) before NutritionScaling.scaled multiplies and rounds. Added opt-in [diagnose-nutrition-rounding.py](../../scripts/diagnose-nutrition-rounding.py), which extracts the two current methods into minimal synthetic Swift types; run `python3 scripts/diagnose-nutrition-rounding.py` from the checkout. Not a CI gate, no provider access. Source-equivalent local execution and extracted-method fixture on Linux Swift 6.2.1 / Swift 5 mode: 3 failures, 4 passes (exit 1 expected for current defect). 10.9 × 2 -> 20 vs expected 22; 0.9 × 10 -> 0 vs 9; 26.15 × 2.05 -> 53 vs 54. 400 × 0.25 -> 100; 5.75 × 0.5 -> 3; explicit zero and missing remain distinct. Harness verified on a temporary tree containing copied exact method bodies, not a complete checkout or app. Correct future implementation by rounding once at final display/storage boundary, validate finite/nonnegative amounts and safe range before Int conversion. Re-run actual source diagnostic after checkout and fix; add proper app-level unit/round-trip tests; source refactors may require adapting diagnostic extraction. No runtime fix yet.

## Follow-up — local erase and lookup race review

- The current DeleteAccountView and LocalStorageSettingsView call LocalUserService.deleteAllLocalData directly. That method revokes provider consent, changes eraseGeneration, deletes stored rows, resets encrypted file data and clears several caches. These are source-level safeguards, not proof of erase success on device.
- Legacy DataDeletionRequestView still promises team review, cancellation and email confirmation; DataDeletionService.processDataDeletion calls full erase then saves a completed request containing user name/email/reason. If reachable, this contradicts the local-only UX and may recreate personal data after erase. Active settings route sampled uses the newer direct erase; legacy reachability remains unverified (GitHub code-search result indexed main, not 2.0). Treat as P1 conditional blocker, verify project/routes/references, retire or reconcile legacy flow only after baseline. Add synthetic canary for name/email/reason after erase and relaunch; inspect all stores, not just row counts. Do not erase real data.
- Lookup transport checks current Boolean permission before and after request. A revoke-then-reenable sequence can restore that Boolean while older work is still outstanding. Some views cancel on change, but full route coverage is unverified. Require per-provider consent generation plus erase generation and cancellation checks at dispatch, response, cache and display; test stale completion with mocked transport. No actual unauthorized disclosure established.
- SpeechCaptureService explicitly downloads missing speech assets before starting transcription; first-use offline voice capture may be unavailable. Test first-use/installed asset cases separately, preserve manual entry and do not equate local model execution with no network dependency for asset setup.
