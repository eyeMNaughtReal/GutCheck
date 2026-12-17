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

Portable model checks (Swift compiler required):

```bash
bash scripts/test-core-models.sh
```

These checks do not build the iOS app.

## Documentation

- [Development scope](docs/gutcheck-2.0/MASTER_PLAN.md)
- [Pre-test handoff](docs/gutcheck-2.0/PRE_TEST_HANDOFF.md)
- [Validation checklist](docs/gutcheck-2.0/VALIDATION.md)

Subscriptions are disabled until approved App Store Connect products and purchase configuration are supplied. No live charges or feature restrictions are enabled in this development build.

Journal observations are not clinical diagnoses. Missing records do not establish absence of symptoms, adequate nutrient intake, or food tolerance.
