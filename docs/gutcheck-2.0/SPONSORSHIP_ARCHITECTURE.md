# Direct sponsorship — proposed technical architecture

December 17, 2026. Approved commercial direction: multiple direct sponsors for Free, no advertising for Plus. This document specifies future behavior only; it is not runtime implementation, a sponsor contract, or approval to activate advertising. Complete the baseline iOS build and regression tests first. See [ADVERTISING_PLAN.md](ADVERTISING_PLAN.md).

## Phase A — bundled campaigns (no new service)

The first implementation should use a small, reviewed, bundled campaign catalog. Start with at most four simultaneously eligible campaigns, a proposed capacity that can be revised before implementation. A user can see at most one sponsored card at a time. No sponsor tracking or external advertisement SDK. There is no need for an administrator login or remote database for this phase.

A campaign record should contain only public creative metadata:
| Field | Rule |
| --- | --- |
| campaignID | Opaque unique campaign identifier, not a user identifier |
| sponsorDisplayName | Approved name and branding rights |
| headline / body / actionLabel | Plain text, reviewed claims, accessible wording |
| imageAsset | Optional bundled image with reviewed alternative text; no remote pixel |
| destination | Exact approved generic HTTPS URL; no query, fragment, credentials or tracking parameters |
| startsAt / endsAt | Explicit UTC instants, start inclusive and end exclusive |
| weight | Positive bounded integer, initially equal for active campaigns |
| enabled | Explicit approval; missing or malformed values fail closed |

Keep contracts, invoices, prospect records, commercial fees and negotiation notes outside the public code and client catalog. Do not store health data or device identifiers in the catalog.

### Display and rotation

- Only Today, below primary activity, with a persistent clear Sponsored/Advertisement label. No advertising in journal detail, entry flows, medication, analysis, export, notifications or widgets. No card if no eligible creative; no reserved gap.
- Require configured StoreKit and a resolved Free entitlement, explicit release advertising enablement and an approved active campaign. Suppress while entitlement is unresolved, stale or being refreshed, while purchases/restores are in progress, and for verified Plus. Never infer Free merely from an empty initial entitlement list or a failed request.
- Use local random weighted selection among eligible campaigns, independent of any personal context. Equal weights give equal expected opportunities, not guaranteed impression shares. Freeze selection during the session; no auto-refresh or replacement on dismissal. No health, profile, location, search, journal or device identifier input.
- Cap at one visible card per foreground session and one first display per local calendar day. Persist only the last local display date and necessary non-identifying timing state; suppress repeat displays conservatively on time-zone/clock rollback or ambiguous cap state. Do not treat a view construction as an impression. No cross-device or reinstall guarantee, no individual reporting.
- Re-evaluate when entitlement, campaign date or approval changes. Remove immediately on verified Plus or ineligible state; dismiss until the next eligible day/session. Provide accessible report/dismiss controls, no tracking redirect or automatic navigation. A user-selected external link opens the reviewed site in the system browser; the external site may have its own privacy practices.
- No clinical endorsements, drug-specific offers, referral commissions, health-data targeting or sponsor influence over journal observations. Review sponsor creative and landing page before activation.

### Proposed components (names illustrative, no files created)

| Component | Responsibility |
| --- | --- |
| CampaignCatalog | Decode, validate and filter bundled approved creative |
| SponsorshipEligibility | Pure decision from explicit enablement, resolved entitlement, placement and date |
| SponsorshipRotation | Weighted random choice, injected randomness for deterministic tests |
| LocalDisplayCap | Local cap; no network, no journal access |
| SponsoredCard | Accessible SwiftUI display, dismissal and reporting |
| SubscriptionManager adaptation | Explicit entitlement resolution state and lifecycle refresh; no ad decision based solely on hasVerifiedSubscription |

No dependency on journal repositories, HealthKit or analytics. Separate pure models from SwiftUI and StoreKit to allow portable tests. Never add ad activation to the pre-validation build.

## Phase B — optional remotely managed creative (separate approval)

Only consider after first validated release and commercial need. A private owner-only management surface can prepare and review public campaign manifests. Start with manual publication rather than building a custom admin server. Host on a suitable commercial HTTPS service; clients fetch a single identical manifest only after advertising and privacy gates are satisfied. No user-specific configuration, cookies, identifiers, targeting or analytics; network metadata such as IP may still be processed by hosting, so review retention and disclosures. Never contact the sponsor server to populate cards.

Require signed, versioned, size-bounded manifests with embedded verification public key, strict schema and validity windows; reject malformed, untrusted, expired, replayed or unsupported manifests. Review key rotation, rollback protection, host allowlist, fail-closed behavior and cached creative expiry. A short manifest lifetime bounds delay of remote revocation; an offline device cannot guarantee instant removal. A disabled manifest removes campaigns on the next successful refresh; expired/unavailable configuration hides ads. If remote creative assets are later needed, validate size, MIME, integrity and same approved host; no scripts or interactive web embeds. No tracking in creative links. Actual implementation requires a separate security and privacy review.

### Owner workflow

Draft → review creative and destination → confirm signed agreement/rights and dates → approve → publish/schedule → active → expire or suspend. Keep billing and internal prospect data in private records, not the delivered manifest. Enforce administrator MFA, least privilege, publishing authorization, audit trail, backups and revocation; do not place signing secrets in GitHub or client. Review every change. No additional account or infrastructure created now.

## Acceptance cases (all pending)

| Case | Expected result |
| --- | --- |
| No configured campaigns / malformed creative | Nothing displayed |
| Unresolved entitlement / purchase pending / restore / verification failure | Nothing displayed |
| Verified Plus, including renewal or grace entitlement | No ad; remove visible ad |
| Verified Free and active approved campaign | One card only in permitted slot, subject to cap |
| Multiple active equal-weight sponsors | Approximate uniform distribution over seeded test selections; no guaranteed real delivery |
| Future, expired, disabled or unapproved campaign | Never selected |
| Scroll/re-render/foreground repeatedly / dismiss | No repeat display beyond cap; no replacement |
| Clock rollback, timezone change, reinstall, offline | Conservative suppression on ambiguous state; reinstall limitation documented |
| Permission denial / no network / manual entry | Logging and journal never blocked by advertising |
| Tap external destination | Explicit generic URL only; no tracking or health parameters |
| VoiceOver, large text, dark mode, Reduce Motion | Clear ad identity, reachable dismiss/report controls, no focus stealing |
| Network inspection with synthetic data | Bundled phase makes no ad request; no personal data sent by ad logic |
| Remote signature/expiry/rollback failures (future phase) | Reject configuration and hide ads |

Prior to activation, complete signed archive validation, provider/data-flow review, policy/manifest and App Store disclosure updates, age rating and sponsor agreement review. No advertiser is currently approved. No sponsor identity, offer price or acquisition information is published by this specification.
