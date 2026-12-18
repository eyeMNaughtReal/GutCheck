# GutCheck 2.0 design system

## Brand
A little better, together. Warm, calm, nonjudgmental. Gus is an optional companion, not a clinician.

## Palette
| Role | Light | Dark (proposed) |
|---|---|---|
| Primary action fill | #6B5B7E | #6B5B7E |
| Decorative lavender | #8B7B9E | #B6A6CB |
| Decorative mint | #9DCCCC | #9DCCCC |
| Sage surface | #E2EFEB | #30443F |
| Background | #F7F6F9 | #1C1A23 |
| Card | #FFFFFF | #302B3A |
| Main text | #292633 | #F7F6F9 |

White on plum is suitable for normal text; mint and lavender are decorative, not default text colors. Use separate foreground tokens for links and action fills in dark mode. Preserve existing warning/error/success colors until semantic call sites are audited. ColorTheme.accent currently doubles as moderate symptom severity; do not replace it with mint without separating these roles. Audit legacy assets and system AccentColor before migration.

## Components
Use existing Typography and HapticManager. Semantic text styles, minimum 44pt touch targets, adaptive layouts, 16pt standard inset, 8pt spacing grid, 16–24pt card corners. Prefer native controls and navigation; glass only on navigation/control surfaces, not every card. Avoid fixed text heights. Support VoiceOver, Dynamic Type, contrast and dark mode.

## Gus and motion
Abstract mint stomach silhouette, rounded limbs, dark eyes, restrained blush, friendly neutral smile. States: idle breathing/blink, thinking, comforting, celebrating learning. No judgment of food, symptoms or missed logs. Optional mascot; Reduce Motion disables loops, parallax and bounce. Decorative art hidden from accessibility; meaningful state expressed in text. Morning lavender/peach, afternoon sage/mint, evening plum; separate sky, distant hills, foreground and mascot layers. Prefer scroll-driven subtle parallax; no continuous motion sensors by default. Pause animation offscreen/background. Final character artwork pending.

## Current navigation and review

Keep common logging actions visible at standard text size. Today offers a meal shortcut beside the journal heading. Journal keeps its category filters accessible while the week and totals scroll away. Nutrition groups six choices above optional related insights. Insights keeps the comparison window visible and puts its explanation behind a disclosure control. See the [demo walkthrough](DEMO_JOURNAL.md) and [validation record](VALIDATION.md).

## Original rollout plan
Coordinate #430 #422 #423 #420 #455. First build baseline (#454); audit color consumers and contrast pairs, then migrate asset tokens and reusable components, then Today and navigation (#456). No data-model changes in visual foundation. Verify on physical device and supported Xcode; screenshots at standard and accessibility text sizes, light/dark and Reduce Motion.

## Sponsored content (approved direction, not implemented)

Only a small clearly labeled card below Today activity initially; visually secondary to journal actions, distinct from clinical guidance. Respect contrast, Dynamic Type, VoiceOver and touch targets. No layout gap when absent; no ads for Plus or unresolved entitlements. See ADVERTISING_PLAN.md. Existing design tokens and mascot artwork still require iOS verification.
