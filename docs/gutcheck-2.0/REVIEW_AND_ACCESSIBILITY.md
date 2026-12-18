# App Review, accessibility and security test handoff

> See the [local validation record](VALIDATION.md) for completed simulator checks. This earlier checklist remains useful for reproducing scenarios and tracking outstanding device and release work.

Working name GutCheck; replacement name before submission. December 17, 2026. All tests in this document are pending on iOS unless an actual result with build ID and evidence is recorded. Source changes alone are not certification.

## Draft App Review notes

This is a local-first personal digestive health journal and descriptive observation application, not a medical diagnosis, treatment, allergy clearance or drug interaction tool. No account or login is required. Manual journal entry is available without camera, microphone, Photos, Apple Health, Reminders, notifications or online lookup permission. No subscriptions, advertising or premium feature gates are enabled in the current development build.

Suggested reviewer walkthrough (confirm labels against the final tested release):
1. Launch with a clean synthetic profile. Complete or skip the walkthrough. Review the privacy notice. Decline optional system permissions.
2. Log tab > Food and drink: create a manual food item, enter a known ingredient and portion, and save a meal dated yesterday. Do not enter real personal information. Unknown nutrients remain unknown.
3. Log > Log digestive symptom: choose nausea or bloating, record a severity and timestamp within the chosen observation interval after the synthetic meal. Log a separate bowel movement and an explicit daily discomfort check-in. Review entries in Journal and verify editing and deletion.
4. Insights and Nutrition: inspect completed meal observation windows, denominators, overlapping meals, independent symptoms and the recorded nutrient coverage. Change the meal observation window. No food is declared safe or a cause of disease.
5. Log > Manage medications: add a synthetic listed medication, then log a separate dose. Review the distinction in Journal/medication history. DailyMed lookup is optional when approved in the build and requires explicit permission; label identity is not established by a name match.
6. Nutrition > My food profile / My digestive conditions: record optional user-reported restrictions or condition status. Review educational ingredient alternatives and nutrient information without interpreting them as treatment.
7. Settings > Privacy & Security > Online lookup permissions: all providers initially off. Enable only a provider approved for this review, use a generic synthetic search, revoke and confirm manual entry remains available. Actual enabled provider list must be confirmed before submission.
8. Settings > Healthcare > Export Health Data for Healthcare Professionals: choose synthetic records, date range, format and categories. Authenticate with the device owner's configured authentication. Verify private notes are absent by default and when omitted. Cancel sharing or save only to a disposable test location.
9. Settings > About GutCheck > Methodology, sources and terms: review methods, references, limitations and license. Settings > Privacy & Security > Privacy Policy: review final policy and published URL.
10. Settings > Your Data > Delete All Data: on a disposable test installation only, confirm deletion and verify empty journal/profile. External Apple service and previously exported copies are not removed by local deletion.

Before pasting into App Store Connect, replace the working name; update actual build, feature availability, URLs and hardware requirements; verify navigation; remove unsupported claims. Provide reviewer contact name, phone and email privately, and attach applicable regulatory or licensing documentation. No demo account is needed for the current no-account design. If subscriptions are enabled later, provide the appropriate sandbox/review purchase instructions and any applicable access arrangement. Do not include production API keys, health records or personal credentials.

## Accessibility evaluation

Apple's Accessibility Nutrition Labels should reflect common tasks on the actual supported device families, not merely SwiftUI source. Record version, build, device/OS, setting, test case, observed result and sanitized evidence privately. Do not assert any label until criteria are met.

| Test area | Required verification | Status |
| --- | --- | --- |
| VoiceOver | Reach and identify all five tabs, back/close, custom food, rating controls, date picker, Save, errors, review counts, consent, export and destructive confirmation. Read chart meaning, units and denominators; decorative Gus and compound icons do not interrupt reading. | Pending |
| Voice Control | Navigate, enter/edit food and symptoms, choose a provider and save using visible named controls, including duplicate labels and custom components. | Pending |
| Larger Text | Common tasks at normal and accessibility sizes, including at least 200% enlargement per Apple's criteria. No clipped critical information, inaccessible buttons or horizontal-only form layouts. | Pending |
| Dark Interface | All common tasks and modal screens readable in light/dark appearance, including warnings, input focus and charts. | Pending |
| Differentiate Without Color Alone | Severity, error, missing-value, selected, warning and coverage states are distinguishable through words/icons/shape, not just color. | Pending |
| Sufficient Contrast | Check actual foreground/background contrast in both appearances, including plum/mint components, secondary text and disabled/selected controls. | Pending |
| Reduced Motion | Turn on system Reduce Motion; check Gus, onboarding, scroll/parallax, transitions and no essential action requires animation. | Pending |
| Captions / Audio Descriptions | Evaluate whether the final release has applicable media and whether common tasks depend on it; do not mark unsupported features as supported. | Pending |
| Touch / navigation | Test reachable controls, 44-point targets where appropriate, rotation if supported, keyboard dismissal, accessibility focus after errors and modal dismissal. | Pending |

Use Accessibility Inspector and actual VoiceOver/Voice Control on compatible hardware. Test fresh and populated synthetic journals, no network, denied permissions and error states. Capture screenshots only after the UI is built. Accessibility claims are pending.

## Security and erasure regression matrix

Use a dedicated simulator or test device, never a user's irreplaceable records. Populate every available local record category with synthetic identifiers and known private-note canaries. No personal records or API secrets in test logs.

- Fresh install and upgrade: verify database directory, main SQLite file, WAL/SHM, legacy files, profile images, encrypted files, temporary report artifacts and any caches for actual file protection and backup exclusion. Confirm CloudKit disabled. Test locked device and unavailable key; errors must not silently overwrite encrypted data.
- Private data: verify ciphertext does not contain canary plaintext, authenticated decryption rejects corrupted data, keychain failures surface correctly. Rotate key only on explicitly confirmed erase or recovery; verify old ciphertext cannot be decrypted after successful rotation. No forensic secure-erasure claim.
- Cancel delete: no records or permissions should change. Confirm delete: inspect each local entity, including legacy deletion-request rows, reminders, condition/restriction/adjustment/wellness files, profile images, cache files and old database. Verify no private notes or stale records in subsequent exports. A new empty owner profile is expected; stable internal profile identifier remains by design.
- Failure paths: simulate locked/unavailable keychain, file removal failure and repository read/write failures; verify partial failure is shown and retry is possible. Do not mistake unreadable record counts for empty storage. Test interrupted deletion and reopening.
- Races: start lookup, Apple Health sync, reminder scheduling, journal/edit or export, then revoke or erase. Verify pending work does not restore erased records, reschedule notices or leak data. Current fixes cover selected search/snapshot/reminder paths; comprehensive repository and export race handling remains an audit item.
- Notifications: inspect pending/delivered notifications after erase, then relaunch and verify no old schedules return. System permission itself remains under iOS control.
- Reminders: create a user-owned list with same name and unrelated reminder. Verify sync and disable only change app-owned marked entries in the stored managed-list identifier. Legacy unmarked reminders are left intact; avoid duplicates by reviewing old reminders manually. Local erase disables sync without promising to erase external copies. Verify authorization changes and failure handling.
- Spotlight: confirm no new journal indexing and verify old search results actually disappear; deletion request is asynchronous and not proof of completion.
- Exports: category toggles, notes excluded in all formats, authentication failure/cancel, long PDF, CSV injection, share cancellation, temporary file cleanup and no automatic network transfer.
- Network: with all providers off, exercise food search, photo/voice recognition, barcode, medication labels and manual entry. Inspect actual requests, host allowlists, credentials and payloads. Enable one at a time only with approved synthetic terms; revoke and repeat. Verify no unapproved provider is contacted. No raw photo/audio transfer claim until confirmed.

## Apple references

- https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels/
- https://developer.apple.com/help/app-store-connect/manage-app-accessibility/voiceover-evaluation-criteria/
- https://developer.apple.com/help/app-store-connect/manage-app-accessibility/larger-text-evaluation-criteria/
- https://developer.apple.com/help/app-review/before-submitting-for-review/complete-review/
- https://developer.apple.com/app-store/review/
- https://developer.apple.com/app-store/review/guidelines/

Do not submit this draft or mark accessibility labels as supported without testing and final owner review.

If advertising is eventually activated, add the specific placements, clearly labeled creative, dismissal/reporting controls, verified-free entitlement handling and protected-screen checks to review and accessibility testing. No ads are currently implemented. See ADVERTISING_PLAN.md.
