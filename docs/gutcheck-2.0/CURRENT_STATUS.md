# GutCheck 2.0 — Current status and documentation index

Updated after the simulator review of 7e69f2a. This is the current entry point for the isolated 2.0 branch. It supersedes conflicting older project plans, not actual source behavior or independently recorded test evidence. GutCheck is a working name; no public release or compliance certification is asserted.

## Decisions and current state

| Area | Current decision or evidence |
| --- | --- |
| Product | Personal digestive-health journal: Record → Discover → Adjust → Evaluate. Not a diagnostic tool, clinical decision system, recipe app, meal planner, fitness tracker or general wellness coach. |
| Platform | Native iOS; project deployment target iOS 27, Swift 5 language mode. Local build and simulator exercises passed. Hardware checks remain open. |
| Architecture | Local SwiftData for core records plus protected local files for additional private journals. No required cloud account, journal server or CloudKit sync. Backup exclusion requested; verify actual behavior. |
| Navigation | AppRoot source defines Today, Journal, Log, Insights and Nutrition. The five tabs were exercised with fictional data. Repeat accessibility checks on the latest layouts. |
| Journal and observations | Source changes cover manual logging, separate timed digestive symptoms, daily discomfort, medication doses, descriptive meal associations, nutrient coverage, ingredient alternatives and healthcare reports. Missing data are not zeroes or evidence of tolerance. No clinically validated predictions or safety claims. Verify each flow on iOS. |
| Optional integrations | Apple Health and optional device permissions. Scheduled logging reminders were retired. See [notification scope](INSIGHT_NOTIFICATIONS.md). Test supported on-device photo/voice-assisted entry and manual fallback. Verify device capabilities and actual permissions. |
| External lookups | USDA, Open Food Facts and DailyMed; independent user consent defaults off and unconfigured Release builds additionally deny providers. No provider approved for distribution. Licensing, retention and terms pending. openFDA is not an approved additional integration. |
| Purchases | StoreKit source exists; products and subscription activation are not configured. All development features remain unlocked. No live payments or website checkout. |
| Business model | Owner-approved direction: Free with limited non-personalized sponsored cards, Plus ad-free with advanced features. Proposed US $4.99/month or $49.99/year; owner-selected US prices; final feature allocation and configuration pending. |
| Ads | Direct sponsorship preferred as initial approach; no live ads, sponsor agreements, advertising SDK or tracking. One card per session and one monetized impression per device per local day initially; protected screens remain ad-free. No health-based advertising. |
| Public site | Static home/story/features/plans, partnership inquiry, privacy, support, terms and methodology source pages. Pre-release drafts, not verified deployed. No website payments, analytics or ad scripts. Commercial hosting/domain and final name pending. |
| Privacy and security | Public and in-app policy v2.5; initial privacy manifest; local erase, provider consent and data protection source work. Final collection declarations, support mailbox verification, legal/clinical review and device tests pending. |
| Release | No App Store Connect products, live subscription, deployment, TestFlight or App Store approval established by this work. Do not merge to main/development without owner approval and complete validation. |

## Evidence and next action

Historical documentation reconciliation workflow: [50131828236](https://github.com/eyeMNaughtReal/GutCheck/actions/runs/50131828236), commit 1479ecd1242e42a826380c78afa08f997b3d35a8, job 154580921085. Privacy/website preflight and portable core model checks succeeded. Required iOS 27 SDK gate failed; iOS build and unit tests skipped. This proves only those completed steps at that commit; later documentation commits require their own checks. No Xcode/device, migration, archive, accessibility, clinical or legal certification in this audit.

The subsequent local Xcode 27.3 run passed 384 unit tests across 47 suites. Five navigation tests passed with a separate fictional journal. Next, verify physical-device behavior, migration, accessibility and signed Release configuration. See [VALIDATION.md](VALIDATION.md) and [PRE_TEST_HANDOFF.md](PRE_TEST_HANDOFF.md).

## Active documentation

| Document | Purpose |
| --- | --- |
| [Simulator demo](DEMO_JOURNAL.md) | Try the fictional journal and sample logging paths |
| [Master plan](MASTER_PLAN.md) | Product scope, navigation and analytical guardrails |
| [Design system](DESIGN_SYSTEM.md) | Visual direction, components and accessibility intentions |
| [Pre-test handoff](PRE_TEST_HANDOFF.md) | Local Mac setup and manual checks |
| [First test session](FIRST_TEST_SESSION.md) | Pending acceptance tests, synthetic fixtures and defect recording |
| [Validation](VALIDATION.md) | Test evidence and outstanding gates |
| [Privacy compliance](PRIVACY_COMPLIANCE.md) | Source-level privacy/data handling review |
| [Consumer health compliance](CONSUMER_HEALTH_COMPLIANCE.md) | Applicable law and provider approval worksheet |
| [Release compliance](RELEASE_COMPLIANCE.md) | Licensing, enrollment, encryption and review gates |
| [Review and accessibility](REVIEW_AND_ACCESSIBILITY.md) | App Review draft and device test matrix |
| [Store metadata](STORE_METADATA.md) | Working-name-neutral store metadata and rebrand checklist |
| [App Store preparation](APP_STORE_PREPARATION.md) | Website, publication and submission checklist |
| [Advertising plan](ADVERTISING_PLAN.md) | Approved direction, safeguards and activation requirements |
| [Sponsorship architecture](SPONSORSHIP_ARCHITECTURE.md) | Proposed bundled campaigns, privacy-first rotation and future management |
| [Referral pricing](REFERRAL_PRICING.md) | Annual referral pricing, one-time rewards, eligibility and offer tests |
| [Feature entitlements](FEATURE_ENTITLEMENTS.md) | Proposed Free/Plus allocation, lifecycle and offline entitlement rules |
| [API and offline audit](API_OFFLINE_AUDIT.md) | Source findings, request budgets, caching and offline design |
| [Commercial QA](COMMERCIAL_QA.md) | Pending subscription, API, offline, sponsor and release acceptance cases |
| [Remediation backlog](REMEDIATION_BACKLOG.md) | Prioritized source defects, portable diagnostics and release blockers |
| [Persistence](../persistence.md) / [Repositories](../repository-pattern.md) | Core local architecture and migration notes; validate examples against source |
| [Contributing](../contributing.md) / [Working instructions](../../CLAUDE.md) / [Copilot instructions](../../.github/copilot-instructions.md) | Development conventions |
| [Security](../../SECURITY.md) | Private reporting and proposed response targets |
| [Public site](../index.html) / [Partnerships](../partners.html) / [Privacy](../privacy.html) / [Support](../support.html) / [Terms](../terms.html) / [Methodology](../methodology.html) | Public-facing drafts |
| [Bundled policy text](../../GutCheck/privacy_policy.txt) | Reference copy, v2.5; in-app manager maintains matching core policy |

## Historical documents

Preserve original [vision](../VISION.md), [old overview](../documentation.md), [accessibility checklist](../accessibility.md), [accessibility progress](../accessibility-progress.md), [old colors](../color-system.md), [insights system](../insights-system.md), [navigation plan](../navigation-plan.md) and [profiling report](../performance-profiling.md) as historical records. Their prior feature proposals, implementation dates and completion claims are not current requirements or release evidence. The root [CHANGELOG](../../CHANGELOG.md) is main-branch release history maintained by existing CI; retain the automation marker and do not insert unshipped 2.0 changes as releases.

## Remaining owner decisions and review

Final name and legal operator, geographic distribution/age rating, enrollment and entity structure, clinical/privacy/licensing assessments, support retention and rights process, commercial host, final prices and product IDs, paid feature allocation, sponsor arrangements and approved provider configuration. No new account or purchase required for this documentation pass. Budget and revenue estimates are scenarios, not commitments or guarantees; provider fees/terms and tax/insurance/legal costs need current quotes and review before commitments.

## Subsequent verified CI evidence

[Run 50137436938](https://github.com/eyeMNaughtReal/GutCheck/actions/runs/50137436938), job 154600644916, commit e7a67783ea90737d696bbec11549111043997ca4: expanded privacy/website source preflight and portable model smoke checks passed; iOS 27 SDK gate failed; full iOS build and tests skipped. Verified job steps; later design documents are not runtime validation.

## Commercial and offline review

Source review identified an unresolved-vs-Free entitlement ambiguity, nonpersistent recent foods, hidden provider errors, assisted-search fan-out, rate-limit gaps and potential OFF non-mass serving scaling. These are pending remediation after the first baseline build and ownership decision, not completed fixes. No production entitlement, cache or sponsor code added. Detailed tier allocation remains proposed. See the three new specifications above.

Further source diagnostics reproduced fractional calorie truncation (three of seven synthetic cases failed); legacy deletion route and consent generation need verification. See [remediation backlog](REMEDIATION_BACKLOG.md). No production fix or full iOS test yet.

See [referral pricing](REFERRAL_PRICING.md) for the owner-selected $39.99 first-year referral offer and one-time referrer reward. Seasonal sales canceled; no live offer configured.
