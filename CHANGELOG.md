# Changelog

<!-- changelog:last_sha=a6852b251725a3b52a0931c851f13358d2d88706 -->

All notable changes to GutCheck, newest first. Each section is dated by the day
the work reached `main`.

New sections are prepended automatically after every successful CI run on
`main`; the marker above records where the bot last read from. See CLAUDE.md
before editing this file by hand.

## 2026-12-18

- docs: refresh the GutCheck landing page and point readers to 2.0 (2448ac0)

## 2026-09-22

- Log a meal by speaking it (344bc93)
- Sweep the remaining empty states onto ContentUnavailableView (bb409c5)
- Show per-day logging indicators on the dashboard week strip (a363699)
- Add per-day log summaries for a span of days (ca74d37)
- docs(changelog): update after successful CI on main [skip ci] (798c67e)

## 2026-09-21

- Guard CodeQL's Swift analysis on the iOS 27 SDK too (021a7c8)
- Clear the remaining deprecated SwiftUI modifiers (31fc387)
- Use a native DatePicker on the logging screens (6ad8128)
- Give the Log Medication empty state somewhere to go (fc59397)
- Report the real Apple Health connection state (907fb56)
- Skip the CI build when the runner has no iOS 27 SDK (394fa85)
- Identify a plate as one named dish, not its visible toppings (cf45350)
- build(deps): Bump github/codeql-action from 4.37.4 to 4.38.1 (8a0b7d3)
- chore: remove unreachable views and rehome the extensions they carried (5916403)
- chore: remove empty and untargeted scratch files (86248f2)
- refactor: format dates and numbers with FormatStyle (39f5057)
- ci: select the newest Xcode for the iOS 27 SDK (3c10df1)
- feat: identify foods from a plate photo (34e0be6)
- ci: correct the runner comments (72c74a6)
- ci: build on macos-26 for the iOS 27 SDK (f7650bb)
- feat: narrate dashboard insights with the on-device model (8f6dba8)
- fix: record pain levels at the severity the user chose (4eed196)
- refactor: move HealthKit onto async query descriptors (ead1c44)
- chore: retire vestigial Combine, fix concurrency in EventKit and formatters (17683e1)
- build(deps): Bump actions/checkout from 4 to 7 (3499ccc)
- docs(changelog): update after successful CI on main [skip ci] (ebf2d97)

## 2026-08-09

- fix(serving): recognise comma-decimal labels, scale risk badge icon with type (#409) (d771c31)
- Log foods at a real serving size instead of per 100 g (#359) (#407) (1a1c92f)
- feat(risk): persist the meal risk assessment and surface it in history (#360) (#405) (b97462d)
- test: make the nil-mealId test actually exercise the nil branch (#406) (675667c)
- docs(changelog): update after successful CI on main [skip ci] (68e5016)

- fix(risk): stop reporting 'no data' as 'no risk' (#356) (#403) (e2d15ca)
- docs(changelog): update after successful CI on main [skip ci] (b557f17)

## 2026-08-07

- fix: address Copilot review on #400 and repair CHANGELOG.md structure (#401) (3156286)
- docs(changelog): update after successful CI on main [skip ci] (dd3931e)

### Fixed
- Meal lists showed the meal type ("Lunch") instead of the saved name, so two lunches on the same day were indistinguishable. The save confirmation also appeared over a form the app had already cleared, which read as a failure (#363)
- Vitamins & Minerals always showed no data for searched foods. The search path wrote nutrition detail keys (`calcium_dv`, `iron_dv`, …) that the detail view never read (#362)

### Changed
- Corrected stale comments describing changelog-workflow loop prevention, left inaccurate by the retarget onto `development` (#397)

## 2026-08-05

### Fixed
- The app did not compile on either branch. `NutritionDetailsView` called `Self.normalizedNumber`, which lives on the sibling `UnifiedFoodDetailView`; extracted to `NutrientValueParser` so both can reach it (#392)
- Full nutrition details reworked to show complete, non-duplicated nutrient data (#386)

### Changed
- `main` and `development` reconciled after diverging in both directions (#392)
- `CHANGELOG.md` is now a real changelog — newest first, dated by when work reached `main` — and the convention is documented in CLAUDE.md (#391, #394)
- Bumped `github/codeql-action` 4.37.3 → 4.37.4 (#390)
- Changelog automation retargeted to commit on `development` instead of `main`, whose ruleset rejects direct pushes (#395)

### Security
- Changelog automation no longer triggers itself. `ios.yml` runs on every push to `main`, so the bot's own commit started a build whose success re-ran the bot, indefinitely. Guarded with `[skip ci]` and a commit-message check (#393)

## 2026-08-02

### Added
- Changelog is now updated automatically after each successful CI run on `main` (#388)

### Fixed
- Ambiguous `Double.init` compiler error in `FoodSearchModels.swift` (#387)

## 2026-08-01

### Fixed
- Declared allergens are now read from OpenFoodFacts' structured `allergens_tags`, and ingredient text is requested in English. A Big Mac listed `Lait`, `Oeufs` and `Moutarde` among its ingredients while reporting neither dairy, egg nor mustard as an allergen (#377)
- Ingredient lists no longer split through brackets, so compound entries stay intact instead of becoming unbalanced fragments like `Sauce (Eau`. Placeholder values such as `undefined` are dropped, and the trailing "contains" declaration is no longer counted as ingredients (#377)
- Nightshade compounds are attributed per plant. Potatoes reported capsaicin, which occurs only in chillies, and α-tomatine, which is the tomato glycoalkaloid — the former is what tagged McDonald's fries "Spicy" (#357)
- Sweet potato no longer inherits potato glycoalkaloids; it is Convolvulaceae, not a nightshade (#357)
- Sodium and other minerals displayed roughly 1000× too low. They were stored in grams and rendered with an `mg` label, so a Big Mac read `0 mg` (#355)
- Vitamins A and D were labelled `mg` despite being stored in micrograms (#355)
- Numbers written into `nutritionDetails` now use a fixed locale, so a comma decimal separator can no longer be misread as thousands grouping (#355)

### Changed
- Solanine severity lowered from high to medium, with dose context. Trace amounts are normal in any prepared potato; the previous wording warned of neurological symptoms and cellular damage without qualification (#357)
- Every build target is constrained to iPhone: `SUPPORTED_PLATFORMS` now covers the app target rather than only the test targets, Mac Catalyst is off, and the device family is iPhone-only throughout (#367)
- CodeQL action pinned to 4.37.3 (#354)

### Security
- Personal information removed from `docs/VISION.md`, and the commits containing it purged from branch history
