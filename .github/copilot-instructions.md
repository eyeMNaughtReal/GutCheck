# Copilot Instructions for GutCheck 2.0

Current scope and decisions: [master plan](../docs/gutcheck-2.0/MASTER_PLAN.md), [current status](../docs/gutcheck-2.0/CURRENT_STATUS.md), [validation](../docs/gutcheck-2.0/VALIDATION.md) and [working instructions](../CLAUDE.md). Work on gutcheck-2.0 only until the owner approves integration. No new major features before the first full iOS build/test cycle.

## Architecture
- Native SwiftUI, SwiftData repositories for core records and protected local files for additional private journals. No mandatory account, Firebase, CloudKit synchronization or remote journal backend.
- AppRoot exposes Today, Journal, Log, Insights and Nutrition; use AppRouter and RefreshManager. Follow existing feature folders and Swift Observation patterns.
- Keep descriptive observations separate from medical claims. Do not introduce sleep, stress, activity, recipe or meal-planning features. Do not infer missing data as zero or safety.
- Optional HealthKit integration. Scheduled logging reminders have been retired. External USDA, Open Food Facts and DailyMed requests require separate user consent and explicit Release provider approval. No sensitive records in network requests, logs or test fixtures.
- Free with limited non-personalized sponsored cards and ad-free Plus is planned. No live ads, premium gates, tracking SDKs or payments currently enabled. Never use health data for advertising.
- Use existing ColorTheme, typography and 2.0 design system; verify accessibility and dark mode.

## Development and verification
- Xcode with iOS 27+ SDK, Swift 5 language mode in project settings. Open GutCheck/GutCheck.xcodeproj.
- From repository root: python3 scripts/check-privacy-source.py; bash scripts/test-core-models.sh; bash scripts/test-ios.sh SIMULATOR_UDID on compatible Mac. See VALIDATION.md for exact evidence and limitations.
- GitHub Actions .github/workflows/ios.yml runs source/portable checks and requires the SDK for 2.0 iOS compilation/unit tests. Never equate skipped steps with success or claim device validation without evidence.
- Preserve local Secrets.swift; no real credentials or health information in GitHub. Use synthetic data and disposable test installations.
- Respect release gates, owner decisions and the working name. Update current documentation when behavior changes; retain historical notes as historical.
