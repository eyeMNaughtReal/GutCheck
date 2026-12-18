# GutCheck 2.0

GutCheck is a local-first digestive health journal for iPhone. Log a meal, record how you feel and look back at what happened over time. Manual entry works offline and requires no account.

**Development branch** · This guide covers [`gutcheck-2.0`](https://github.com/eyeMNaughtReal/GutCheck/tree/gutcheck-2.0). The [default branch](https://github.com/eyeMNaughtReal/GutCheck/tree/main) has a different feature set. Device and release validation are still in progress.

## Explore the journal

| Tab | What you can do |
| --- | --- |
| Today | Check in, review recent entries and open the meal builder in one tap. |
| Journal | Choose a day, filter entries, switch between grouped and timeline views, and inspect nutrient totals. |
| Log | Record food, bowel movements, digestive symptoms, daily wellness or medication doses. |
| Insights | Review weekly patterns and compare reported symptoms with foods, portions, preparation and medication timing. |
| Nutrition | Explore meals, nutrient coverage, food compounds, dietary preferences, alternatives and adjustments. |

Foods recorded together can share a report. Timing alone cannot identify the cause of a symptom or establish food safety. Missing data should never be interpreted as zero.

## Try the fictional journal

Use a Mac with Xcode 27, the iOS 27 SDK, a compatible simulator and Python 3. Local testing used Xcode 27.3. The project uses Swift 5 language mode.

1. Check out `gutcheck-2.0` and open `GutCheck/GutCheck.xcodeproj`. Select the GutCheck scheme.
2. The build expects an ignored local configuration file. On a new checkout, consult the mock configuration step in the [iOS workflow](.github/workflows/ios.yml). Preserve any existing configuration. Keep credentials out of Git.
3. From the repository root, list simulator devices with `xcrun simctl list devices available`. Substitute a dedicated simulator's identifier below.

```bash
bash scripts/demo-ios.sh SIMULATOR_UDID sample
```

Look for **DEMO · Fictional journal**. This separate Debug installation contains 30 days of example records. Reuse the same instance name to keep edits, or choose another name for a fresh journal. See the [demo walkthrough](docs/gutcheck-2.0/DEMO_JOURNAL.md).

## Run tests

```bash
bash scripts/test-ios.sh SIMULATOR_UDID
```

The script runs source checks, portable model checks and the iOS unit tests. Run UI tests separately. The [validation record](docs/gutcheck-2.0/VALIDATION.md) describes the tested scenarios and outstanding work.

## Privacy and participation

Journal records stay on device by default. External lookups require separate consent. Review selected data before sharing a healthcare report. Use only fictional records in screenshots, tests and issue reports.

- [Project status and documentation](docs/gutcheck-2.0/CURRENT_STATUS.md)
- [Design system](docs/gutcheck-2.0/DESIGN_SYSTEM.md)
- [Privacy review](docs/gutcheck-2.0/PRIVACY_COMPLIANCE.md)
- [Contributing](docs/contributing.md) · [Report a security concern](SECURITY.md) · [License](LICENSE)
