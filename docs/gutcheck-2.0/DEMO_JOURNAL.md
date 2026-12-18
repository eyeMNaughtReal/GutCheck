# GutCheck simulator demo

Complete the [local setup](../../README.md#try-the-fictional-journal). Run from the repository root and replace SIMULATOR_UDID with a dedicated device identifier from `xcrun simctl list devices available`.

```bash
bash scripts/demo-ios.sh SIMULATOR_UDID sample
```

Look for the purple **DEMO · Fictional journal** banner on Today. Use fictional entries only. This Debug simulator build uses GUTCHECK_DEMO and a separate bundle identifier per instance. Reusing the same name preserves edits. For fresh data, replace sample with a new name such as walk2. No reset is necessary.

DemoJournal.swift seeds an empty demo container once. The 30 days end on the first launch date. That day's times are compressed into elapsed hours to avoid future records. Even dinner may appear early in the morning. Later launches keep the original dates.

## Walkthrough

1. Open Journal and switch days, filters and grouping. The initial set contains 90 meals, 30 bowel movements across all seven types, 20 other symptoms and 26 check-ins. Compare explicit zeros and missing check-ins.
2. Under Log, choose Food and drink and photo recognition. Choose Review sample photo results, adjust a portion and use Confirm and save meal. For extra foods or notes choose Add to draft and finish with Save Meal. Reopen the app and check Today's journal. Try the sample transcript and barcode separately. With lookups off, tap Add Food Item and enter a name. Check that Add to Meal returns to the draft and enables Save Meal.
3. Open medication history and check the ten recorded doses. Explore the active and inactive products and sample label sections.
4. In Insights, review the weekly summary and compare food, portion, preparation and medication observations. In Nutrition, open Daily nutrition for meal history and recorded nutrient intake. Review the lactose and peanut profile, reflux concern and active and completed adjustments.
5. From Today, open Settings → Healthcare reports & export → Options. Inspect the selections without sharing. Use a separate instance for tests that change the profile.

The fixtures bypass live recognition and external lookups. They exercise review and journal workflows. They do not validate recognition accuracy, allergen safety, real medication labels, Health permissions, sharing, or camera and microphone hardware. The demo skips onboarding. Use normal unit tests separately.

## Accessibility and timing checks

Use a separate instance named `access` for repeated saves. Each completed trial adds a fictional meal. Keep the sample journal separate so its totals remain predictable.

- With Today visible at standard text size, start the timer immediately before tapping Log. Choose Food and drink, photo recognition, Review sample photo results and Confirm and save meal. Stop when Meal Saved appears. Exclude launch and alert dismissal. Repeat three times. Record corrections separately.
- Repeat the path at accessibility medium and the largest accessibility size. Check that all four portion controls identify both the ingredient and its quantity, and that the last action scrolls into reach.
- Check the Journal calendar, category filter, grouped and timeline views, daily nutrition and record details. Check that a selected date and each nutrient value are understandable without color.
- In Insights choose Symptom charts. With accessibility text or VoiceOver enabled, check that the timeline starts in list mode. Switch to the graph and back.
- On a physical device with VoiceOver, use swipe navigation, double-tap activation and the headings rotor. Verify the focus order through sheets, errors, confirmation and return to Today. Confirm that labels, values and selected states are spoken once and that the slider can be adjusted. Include increased contrast, dark mode and landscape.

XCTest accessibility audits can identify layout and labeling issues. Test speech and gestures separately. The sample path bypasses the camera and model, so its timing does not measure real recognition latency.
