# Free / Plus feature allocation and subscription lifecycle

December 17, 2026. Proposed detailed allocation for owner review; Free with limited sponsorships and ad-free Plus is the approved business direction. Prices remain proposed US $4.99/month or $49.99/year. No feature gate, subscription product or advertising activation is authorized by this specification. Keep development features unlocked, no ads or charges. First complete baseline iOS validation.

## Proposed feature allocation

| Capability | Free | Plus | Notes / release condition |
| --- | --- | --- | --- |
| Manual food, ingredient, portion, water logging; edit/delete | Yes | Yes | Unlimited journal entries |
| Bowel, timed digestive symptoms and daily discomfort | Yes | Yes | Separate records; no lifestyle expansion |
| Medication list and actual dose history | Yes | Yes | No diagnosis or treatment advice |
| Full local journal, search, filters, history | Yes | Yes | No history retention paywall |
| Reuse existing journal foods | Yes | Yes | Proposed journal-backed feature; current recent-items list is not persistent |
| USDA/OFF search and supported barcode lookup | Yes | Yes | Approved provider + consent + online; active barcode UI not yet verified |
| Native accessibility input, including system dictation | Yes | Yes | Never gate accessibility |
| Photo recognition and AI whole-meal extraction | No | Yes | User review, model/hardware availability, manual fallback; no invented weights |
| Basic descriptive food associations and symptom trends | Yes | Yes | Counts, denominators, uncertainty, overlap and limitations included |
| Basic recorded nutrient totals/coverage | Yes | Yes | Unknown distinct from zero; no deficiency diagnosis |
| User-entered conditions/restrictions and basic reference context | Yes | Yes | No automatic diagnosis or food-safety decision |
| Ingredient alternatives / reference and safety limitations | Yes | Yes | No recipe or meal planner; essential warnings remain free |
| Advanced compound/co-occurrence analysis | No | Yes | Possible constituents, not measured exposures |
| Portion/preparation comparison and extended observation views | No | Yes | Completed windows and sample constraints |
| Advanced medication timing/context comparisons | No | Yes | Medication listing, doses and available public labeling remain free |
| Advanced nutrient-pattern observations and dietary adjustment comparisons | No | Yes | Existing adjustment records remain readable/editable/exportable |
| Optional HealthKit and local reminders | Yes | Yes | No billing permission coupling |
| Local journal deletion and complete basic export | Yes | Yes | At least machine-readable copy of every supported record category and ordinary readable report; no data-access fee |
| Enhanced analytical reports / extra presentation options | No | Yes | Gate newly generated premium analysis, not underlying records or basic exports; existing exported files outside app remain accessible |
| Privacy, security, accessibility, support, methodology | Yes | Yes | Never a paid benefit |
| Sponsored card | Limited | None | Only verified Free, approved creative and eligible placement |

Allocation is not proof every row exists or is tested. Do not publish new feature promises until verified. No daily usage caps on manual logging, basic exports or accessibility. If a former Plus user has stored premium-created journal records, they must remain readable, editable and exportable. Do not delete, hide or mutate records after downgrade; separate enhanced analysis computation from data access. No forced trial, account or checkout to start journaling. Maintain clear contextual upgrade entry points, not modal interruptions during urgent logging.

## Source audit findings

SubscriptionManager.swift has build enablement + product allowlist, verified StoreKit currentEntitlements filtering auto-renewables/revocations/upgraded transactions, transaction update listener, purchase pending/cancel handling and explicit AppStore.sync restore. GutCheckApp.swift invokes startup and foreground refresh. SubscriptionSettingsView shows returned product price/period, restore and Apple's management link. No configured products/enablement established.

Important gaps before launch:
- hasVerifiedSubscription is only a Boolean over activeProductIDs; an empty set is indistinguishable from initial load, pending/failed verification or confirmed Free. Do not use it alone to decide ad visibility or downgrade.
- refreshEntitlements skips unverified entries and replaces the set; a positive verified entitlement is evidence, but an ambiguous or stale result must not be converted into a confirmed Free state. Concurrent refreshes can overlap; serialize or generation-guard publications and test ordering.
- Purchase pending is a message, not durable explicit lifecycle state. A later transaction update should resolve it; cancellation is not a downgrade. Verify exact product type/ID and entitlement before reporting success.
- Restore currently may describe an empty result as no active subscription even where status is ambiguous. Distinguish restore failure, pending verification and completed authoritative absence.
- Product list availability and purchase verification are separate from entitlement. Loading pricing must not block core use or remove existing Plus benefits.
- Active subscribers currently cannot purchase another plan in this UI; Apple's management flow may allow switching once products are configured. Test monthly/annual same-level plan changes and their actual timing; no duplicate subscription offers.
- No centralized paid-feature authorization, explicit offline policy, subscription status state machine or local StoreKit configuration verified in tree. Add only after baseline validation, with isolated tests. Do not infer absence of all possible alternate routes from this sampled review.

## Proposed state model and permission behavior

| State | Core | Advanced | Ads | UX |
| --- | --- | --- | --- | --- |
| Development/unconfigured | Yes | All existing development functionality | No | Clear test-only notice |
| Resolving / unverified / status unavailable | Yes | Retain valid verified evidence only; otherwise unavailable with explanation | No | Checking / unable to verify; retry later |
| Confirmed Free | Yes | No new premium processing | Eligible if approved and cap permits | Nonintrusive upgrade option |
| Purchase pending / restoring | Yes | Preserve any already-valid entitlement | No | Pending/restore progress; no duplicate payment |
| Verified Plus (including StoreKit grace entitlement) | Yes | Yes | No | Manage plan; cancellation info when verified |
| Renewal disabled but term active | Yes | Yes through verified entitlement | No | Show actual term, no immediate downgrade |
| Verified expiration/revocation/refund with no other active entitlement | Yes | No new premium processing | Only after confirmed Free and eligibility | Explain status; retain records |
| Billing retry outside valid grace | Yes | Only if another verified entitlement exists | Suppress until resolved to confirmed Free | Explain billing state and manage link |

Use StoreKit verified evidence rather than a custom purchase flag or assumed expiration. Apple's currentEntitlements includes subscriptions in subscribed or inGracePeriod states; do not invent an extra grace period. For offline operation preserve only locally available verified StoreKit evidence within its valid status/term; no arbitrary permanent cache or forced online check at each use. If no reliable evidence, core remains available, ads hidden and premium unavailable until status resolves. Offline renewal, refund, grace and account changes may not be immediately known; verify on reconnect/foreground and updates. No promise of indefinite offline Plus. Consider explicit local freshness boundaries only after testing actual StoreKit behavior; no clock-based extension of entitlement. Never require app-owned account for Apple purchases at initial release.

Use one auto-renewable subscription group with monthly/annual plans of equivalent feature level, final product IDs set only after owner approval. Display localized StoreKit price and actual billing interval, benefits, renewal/cancellation, restore, terms and public privacy link before purchase. Confirm grace period and Family Sharing configuration deliberately; seasonal annual offers approved in principle; other offers/trials require separate approval. Handle verified transaction updates, transaction finishing, startup/reconnect/foreground, Ask to Buy, interrupted purchases, plan switching, renewal, cancellation, billing retry, refund/revocation, new installation, App Store account changes and malformed/unexpected product IDs. No web checkout or custom receipt server in initial scope. Reassess Apple rules at release.

## Offline entitlement policy

Core journal and data access must never depend on StoreKit, provider connectivity or ad availability. New premium compute should work from verified locally available entitlement and local data, if the capability is otherwise available. Never erase cached or historical user records because of billing. If verification is unavailable, show a recoverable explanation, preserve unsaved drafts and suppress ads. Do not send health details in receipt, telemetry, support link or billing payloads. No persistent health journal in billing infrastructure.

## Acceptance and implementation sequence

1. Baseline build and test. Confirm exact routes and current outputs. Freeze new production proprietary code pending owner licensing decision.
2. Define typed feature IDs and explicit entitlement resolution; test pure decision table with fake input.
3. Wire centralized gates at UI and action/service boundaries (including direct navigation, exports, background and deep links); no inaccessible affordances or gate on essential functionality.
4. Configure local StoreKit test products, then separately App Store sandbox approved product IDs, no real purchases in testing. Test lifecycle and local/online transitions.
5. Review all paywall wording, website comparison, local subscription UI and App Review notes together. Do not activate ads until separate sponsor, privacy and accessibility review.
6. Final approval, signed archive, device tests and evidence. See [COMMERCIAL_QA.md](COMMERCIAL_QA.md) and [SPONSORSHIP_ARCHITECTURE.md](SPONSORSHIP_ARCHITECTURE.md).

References reviewed December 17, 2026: https://developer.apple.com/documentation/storekit/transaction/currententitlements ; https://developer.apple.com/app-store/subscriptions/ ; https://developer.apple.com/documentation/storekit/testing-in-app-purchases-in-xcode ; https://developer.apple.com/app-store/review/guidelines/ . No App Store product, account or purchase created.

See [seasonal pricing](SEASONAL_PRICING.md) for the owner-selected $39.99 seasonal annual offer, proposed first-year duration, renewal terms and pending tests. No live offer configured.
