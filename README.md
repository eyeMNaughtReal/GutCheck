# GutCheck 2.0

A local-first iOS digestive health journal. Record food, ingredients, medications and digestive symptoms; review descriptive associations, nutritional coverage, and dietary adjustments; share selected observations with a healthcare professional.

GutCheck is not a diagnostic tool, food safety clearance, treatment recommendation engine, recipe app, meal planner, fitness tracker or weight-loss coach.

## Development status

The `gutcheck-2.0` branch is a pre-validation development build. Full compilation and simulator/device testing require Xcode 27 with the iOS 27 SDK. Do not distribute or merge on the assumption that standalone model checks establish app correctness.

## Getting started

1. Check out `gutcheck-2.0` and open `GutCheck/GutCheck.xcodeproj` in a compatible Xcode.
2. Configure local API credentials as needed for USDA food search. Never commit secrets or signing credentials.
3. Select the GutCheck scheme and an iOS 27 simulator. Use disposable test data before attempting an upgrade of existing records.
4. Build, resolve compiler errors, run the test target, then follow the manual validation checklist.
5. Test hardware-specific capabilities on a supported physical device.

Source preflight and portable model checks (Python 3 and Swift compiler required):

```bash
python3 scripts/check-privacy-source.py
bash scripts/test-core-models.sh
```

These checks do not build the iOS app.

## Documentation

Start with the [current status and documentation index](docs/gutcheck-2.0/CURRENT_STATUS.md). It distinguishes current decisions, source implementation, test evidence and pending release requirements.

- [Development scope](docs/gutcheck-2.0/MASTER_PLAN.md)
- [Pre-test handoff](docs/gutcheck-2.0/PRE_TEST_HANDOFF.md)
- [Validation checklist](docs/gutcheck-2.0/VALIDATION.md)
- [Privacy and compliance](docs/gutcheck-2.0/PRIVACY_COMPLIANCE.md)
- [App Store preparation](docs/gutcheck-2.0/APP_STORE_PREPARATION.md)
- [Advertising safeguards](docs/gutcheck-2.0/ADVERTISING_PLAN.md)
- [Product website source](docs/index.html)

The owner-approved commercial direction is Free with limited non-personalized sponsored cards and ad-free Plus. Proposed pricing is $4.99/month or $39.99/year; final prices and feature allocations remain pending. No live ads, charges, tracking SDK or feature restrictions are enabled. External lookup providers are disabled by default in unconfigured Release builds. The privacy policy is v2.5 and the site is not verified published. GutCheck remains a temporary working name.

Journal observations are not clinical diagnoses. Missing records do not establish absence of symptoms, adequate nutrient intake, or food tolerance.
