# GutCheck 2.0 — Product and design master plan

Status: initial reconciled baseline, 2026-12-17. A little better, together.

## Product
Help people record, discover, adjust and evaluate the relationship between food and digestive symptoms. Preserve native iOS, local SwiftData, existing repositories, HealthKit, reminders, photo/voice/barcode/manual logging and deterministic analysis with optional on-device narration. No backend or accounts by default.

## Experience
Today: friendly greeting, optional Gus mascot, check-in, actionable evidence-backed guidance, quick logging and recent activity. Journal: unified chronological history with meal, bowel, symptom and medication filters. Log: modal entry chooser, preserving existing capture routes. Insights: exposure counts, uncertainty, configurable reaction windows and trends. Nutrition: previously tolerated meals (never guaranteed safe), restrictions, substitutions, nutrient coverage and opt-in adjustment plans. Keep medication management accessible. Introduce the app with a six-step, skippable walkthrough, available again from Settings. Add dismissible tips on Today, Journal, Log, Insights, Nutrition and actual dose entry. No forced profile, subscription or permission prompts. Contextual tips can be reset in Settings. Explain optional external reference lookup and its privacy boundaries.

## Design
Plum #6B5B7E, lavender #8B7B9E, mint #9DCCCC, sage #E2EFEB, porcelain #F7F6F9, ink #292633. Extend ColorTheme and existing typography/haptics; validate contrast, Dynamic Type, VoiceOver and dark mode. Gus is a friendly abstract stomach, optional, never judgmental. Gentle breathing, blinking, celebration of learning, time-of-day scenery and subtle parallax; respect Reduce Motion and battery. Native navigation and selective Liquid Glass where supported. Final artwork pending.

## Intelligence and safety
Keep food recognition as suggestions requiring confirmation; database-backed nutrition and portion selection, never fabricated weights. General symptoms now have a separate timestamped, severity-rated encrypted local journal, without changing existing bowel records or the SwiftData schema. Today offers an explicit daily discomfort rating (0–10); missing days remain missing. Journal has a Wellness filter and chronological entries, with editing and deletion. Independent timed symptom reports are now included in the descriptive exposure calculators. Nutrition offers selectable 0–2, 2–8 and 8–24 hour meal observation windows, with completed windows only; older analysis remains separately scoped. Daily ratings are never converted into timed symptoms. Connect wellness records to healthcare exports and evaluate daily ratings separately; verify persistence, upgrade and deletion on iOS. Audit all analysis paths, including fixed same-day 2–8h window in PatternRecognitionService. Compare exposures with and without reported symptoms, distinguish missing reports, account for overlapping meals and confounders. AI narrates computed facts, not invented associations. Medication observations use actual recorded dose times, not prescription schedules; show eight-hour post-dose reports, overlapping meal/dose windows and a prior-24-hour meal context comparison (minimum three meals per group). These fixed windows are descriptive, not drug-specific pharmacokinetics. Missing doses do not establish non-use. Actual dose and listed medication instructions remain distinct. Unknown amounts are allowed. Drug-reference lookup uses explicitly submitted names and user-selected DailyMed product identifiers; journal records remain local. Product-specific label sections use set ID/version checks and FDA LOINC codes. Complete supported narrative is displayed; complex markup falls back to the full label. Clinical pharmacology is available as a reference. Local literal-term search assists finding digestive symptoms, food names and medication names in source wording. A mention (including negated wording) never establishes a side effect, interaction or safety. Medication observations are also compared within each compound-matched meal group when there are at least three meals per group. Automated comprehensive interaction screening and drug-specific action windows remain gated on validated clinical data and review. No diagnosis, guaranteed food safety, allergen challenges or medication changes. Advice should be practical, nonrestrictive and explain uncertainty; encourage clinical help where appropriate. Preserve local data and explicit export controls.

## Delivery
1. Baseline build/test and reconcile existing documentation and issues.
2. Design tokens, reusable components, accessibility, mascot and motion.
3. Navigation, Today, Journal and consistent logging.
4. Symptom model migration and evidence improvements.
5. Nutrition guidance and adjustment plans.
6. Commercial readiness: StoreKit, privacy review, regression testing, TestFlight and App Store assets.

Existing issues to reuse: #425, #430, #428, #423, #422, #420, #385, #372, #373, #368. Also investigate #435 HealthKit entitlement, #382 test reliability, #378 historical sodium units and #361 ingredient provenance. Do not duplicate or close existing issues without verification.

Provisional monetization: free core logging, history, basic insights, export and Health integration; optional premium advanced guidance and analysis, proposed $5.99/month or $39.99/year subject to validation. No paywall on data access or deletion.

## Engineering guardrails
Work on gutcheck-2.0; no direct main changes. Preserve current data and functionality. Verify actual deployment target and SDK from project settings; older documentation is inconsistent. Build and test on supported Xcode/device before merging. Initial audit sampled source files, not a full build or clinical validation. Reconcile with existing development branch before integration.

## Expanded biochemical and condition context
- Eighteen catalog groups, each with a corresponding compact structural schematic. New groups include peanut, egg, soybean, sesame, fish and crustacean proteins; possible fructose excess; histamine and tyramine. Use exact recorded ingredient names only, distinguish possible constituents from measured exposures, and link authoritative references. Icons are representative, not atomic-coordinate models.
- Optional digestive condition profile: clinician-diagnosed (self-reported), being evaluated, personal concern. No automatic diagnosis, restriction, medication change or adjustment to association scores. Provide condition-specific tracking prompts, selected independent symptom counts over 30 days and educational references. Keep all profile data in encrypted local storage; verify deletion, persistence and export coverage before release.
