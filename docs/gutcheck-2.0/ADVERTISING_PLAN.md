# Advertising design and release gates

Owner-approved direction, December 17, 2026. No live advertising or SDK is approved or implemented. Prices remain proposed.

## Product rules
- Free: limited, clearly labeled non-personalized sponsored cards when available. Plus: no advertising.
- Prefer directly sold, identical sponsorships for all eligible free users, using bundled reviewed creative initially. No third-party ad SDK, remote pixel, scripts, click tracking, device identifier, health-derived audience segment or ad auction in the initial design. An external network would require a separate decision and audit.
- One slot on Today below primary activity; general information pages may be considered later within the same cap. No ads in logging, journal, medication, analysis, reports, notifications or widgets. No launch interstitials, autoplay, sound, overlays or forced interaction. No ad space when there is no approved sponsor.
- Maximum one card per session and one monetized impression per device per local calendar day initially. Keep cap state locally, independent of journal data; do not promise unique-user impression counts or guaranteed delivery. Count only actual visible display if impression accounting is ever introduced; require separate review of any reporting. Prefer fixed-fee sponsorship without individual tracking.
- Default hidden when subscription status is unresolved, subscriptions are unconfigured, user is purchasing/restoring, or a verified Plus entitlement exists. Remove promptly after entitlement changes; never confuse entitlement failure with confirmed Free. Keep core logging, basic export, deletion and journal access available regardless of ads or subscription.
- Label Advertisement or Sponsored prominently; not a health recommendation or clinician endorsement. Review each creative and destination; prohibit misleading health claims, questionable supplements, miracle cures, weight-loss scams and age-inappropriate content. Provide a way to report an ad; where required allow dismissal. No accidental click areas; accessible text, Dynamic Type and VoiceOver.

## Implementation boundaries
No third-party advertiser receives journal entries, Apple Health data, symptoms, medications, conditions, restrictions, photos, identifiers, searches, screen context or inferred health characteristics. Do not request ATT permission or access IDFA for this design. Do not include health data in URLs, headers, referral parameters, logs or analytics. If links are used, open an explicitly selected generic HTTPS destination in the system browser without tracking parameters; explain third-party site privacy separately. A bundled creative requires a release update; remote creative delivery, analytics or advertiser reporting is a separate architecture and privacy review, not implicitly authorized.

## Before activation
- [ ] Complete first Xcode build and regression testing before adding monetization code.
- [ ] Decide final age rating, distribution regions and sponsor eligibility; review Apple advertising rules, HealthKit terms, FTC disclosure guidance, applicable state consumer health privacy law and sponsor contracts.
- [ ] Approve actual creative, destination, pricing and sponsor contract; no commitments to advertisers yet.
- [ ] Implement local placement/cap and fail-closed subscription gating; sandbox test launch, foreground, purchase, restore, cancellation, refund, grace period, offline/unknown entitlement and reinstallation. Verify no ads on protected screens, no disruption of urgent logging, accessibility and no ad requests for paid users.
- [ ] Verify network traffic with synthetic data and audit final binary for SDKs, tracking and unintended disclosures; update website/in-app privacy policy, required consumer health notices, privacy manifest and App Store privacy/age rating answers to reflect actual behavior.
- [ ] Publish verified support/contact information and ad reporting path. Keep ad and payment activation disabled until owner review and tested release.

References for review at implementation: https://developer.apple.com/app-store/review/guidelines/ (2.5.18, 5.1.3), https://developer.apple.com/app-store/user-privacy-and-data-use/, https://www.ftc.gov/business-guidance/advertising-marketing/endorsements-influencers-reviews .

No revenue guarantee, no external accounts created, no user records collected.

See [CURRENT_STATUS.md](CURRENT_STATUS.md) for current project state and [APP_STORE_PREPARATION.md](APP_STORE_PREPARATION.md) for subscription and publication gates. Website and in-app policy v2.5 disclose the planned model, not active advertising.

## Partnership inquiry page

A pre-release [partnership page](../partners.html) and founder story on the homepage are prepared. Direct sponsorships with multiple compatible companies and future strategic collaboration are invitations to discuss, not active offers or agreements. No company names/logos, pricing promises, user counts, endorsements or acquisition negotiations are published. No outreach sent. Owner review of founder wording, final brand, mailbox, hosting, privacy disclosures and actual sponsorship terms remains required before site launch. Keep private prospect lists and acquisition strategy out of this repository. Partnership correspondence uses the existing email contact; do not request health information or journal records.

## Technical design

See [SPONSORSHIP_ARCHITECTURE.md](SPONSORSHIP_ARCHITECTURE.md) for the proposed bundled multi-campaign catalog, local rotation, resolved-entitlement and display-cap rules, and a separately gated remote management option. No advertising code or infrastructure added. Four concurrent campaigns is an initial design proposal, not a commercial promise.

Before implementing, use [FEATURE_ENTITLEMENTS.md](FEATURE_ENTITLEMENTS.md) for the resolved-Free decision and [COMMERCIAL_QA.md](COMMERCIAL_QA.md) for AD-01 through AD-12. Provide in-app explanation of why the ad is shown (confirmed Free, rotation independent of user data) and report inappropriate or age-inappropriate ads, with accessible controls and no required health details. Do not activate ads based on an empty entitlement set alone.
