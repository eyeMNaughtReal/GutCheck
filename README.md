# GutCheck

GutCheck is an iOS journal for recording meals, digestive symptoms and medication doses. Review a day in the calendar or look across several days for patterns you want to discuss with a healthcare professional. A pattern in a journal cannot establish what caused a symptom.

**Looking for GutCheck 2.0?** The [2.0 development branch](https://github.com/eyeMNaughtReal/GutCheck/tree/gutcheck-2.0) has the redesigned Today, Journal, Log, Insights and Nutrition tabs. Its [simulator walkthrough](https://github.com/eyeMNaughtReal/GutCheck/blob/gutcheck-2.0/docs/gutcheck-2.0/DEMO_JOURNAL.md) uses fictional entries in a separate demo app.

## Explore the main branch

| Tab | What you can do |
| --- | --- |
| Dashboard | Review the day and start an entry. |
| Meals | Record food and portions, then revisit meals by date. |
| Symptoms | Log a bowel movement, stool type, pain and urgency. |
| Meds | Manage your medication list and record doses manually. |
| Insights | Explore trends in your recorded meals and symptoms. |

## Privacy and data

GutCheck stores journal entries locally with SwiftData. Some features use external services. For example, searching USDA FoodData Central sends the food query to USDA. Review the permissions requested by each feature and use fictional entries for testing.

Please keep health records, identifiable screenshots and API credentials out of public issues, pull requests and logs. Report vulnerabilities privately using the [security policy](SECURITY.md).

## Build and test

Use a Mac with Xcode, the iOS 27 SDK and a compatible simulator or device. The project targets iOS 27.0.

1. Clone the repository and select the branch you intend to test.
2. For a fresh checkout of `main`, follow the mock configuration step in the [CodeQL workflow](.github/workflows/codeql.yml) for local testing. Keep the configuration untracked and preserve any existing local setup. Live USDA searches require a valid key.
3. Open [GutCheck.xcodeproj](GutCheck/GutCheck.xcodeproj), choose the **GutCheck** scheme and select a dedicated simulator.
4. Choose **Product → Run** to launch or **Product → Test** to run the scheme’s tests.

Use a separate simulator for development if you already have a journal you want to keep. The [2.0 README](https://github.com/eyeMNaughtReal/GutCheck/blob/gutcheck-2.0/README.md) covers the scripts specific to that branch.

## Contribute

- [Open issues](https://github.com/eyeMNaughtReal/GutCheck/issues) and [contributing guide](docs/contributing.md)
- [Persistence](docs/persistence.md) and [repository pattern](docs/repository-pattern.md)
- [Accessibility](docs/accessibility.md) and [color system](docs/color-system.md)
- [Changelog](CHANGELOG.md) and [MIT license](LICENSE)
