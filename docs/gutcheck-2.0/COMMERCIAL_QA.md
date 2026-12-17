# Commercial and pre-release QA matrix

December 17, 2026. All cases are NOT RUN on iOS unless a result is recorded with build SHA, configuration, device/OS and sanitized evidence. This matrix extends FIRST_TEST_SESSION.md and REVIEW_AND_ACCESSIBILITY.md, not replaces them. Do not activate production features or test with real health data. No new runtime implementation.

## Test sequence / environments
1. Source preflight and portable model checks; retain exact command and exit status.
2. Fresh disposable simulator, Debug without configured subscriptions/ads; baseline compile, launch, unit/UI tests, then FIRST_TEST_SESSION cases. Stop on crashes, blank UI, data loss or core-flow failures.
3. After baseline, implement and test proposed feature gates and API changes in isolated feature work. Use mocked transports and injectable clock/randomness/entitlement provider; local StoreKit test configuration with synthetic monthly/yearly products. No production charges or external API traffic.
4. Dedicated synthetic migration fixture from supported prior version (preserve user's actual installation and records); test rollback/recovery without deleting real data. Signed Release/TestFlight and physical hardware separately after owner approval.
5. Actual provider-enabled distribution build only after documented provider approval, synthetic limited traffic and final policies; inspect real request fields and network hosts. Separate legal/clinical/security/accessibility and App Review evidence. No green checkbox from source alone.

## Feature gating, subscription and offline acceptance
| ID | Scenario | Expected |
| --- | --- | --- |
| ENT-01 | Unconfigured Debug / Release | All baseline development functionality accessible; no purchase or ad activation; no hidden production gate |
| ENT-02 | Startup resolving; no connectivity or unverified transaction | Core accessible; ads hidden; no false Free or Plus classification |
| ENT-03 | Verified current monthly/yearly entitlement | All approved Plus features; no ads; localized plan displayed |
| ENT-04 | Purchase success, pending Ask to Buy, cancel, failure | Unlock only verified configured auto-renewable; pending suppresses ads; cancel/failure does not destroy existing benefits; no duplicate charge |
| ENT-05 | Renew / cancel auto-renewal but current term active | Plus until verified term ends; no immediate downgrade on cancellation |
| ENT-06 | Grace, billing retry without grace, expiration/refund/revoke | Follow verified StoreKit status; core preserved; no false permanent access or premature ad; confirmed Free only after authoritative resolution |
| ENT-07 | Restore after reinstall / account change / wrong product | Recover valid entitlement, reject unverified/wrong product, no account or journal leak; no claim local health journal restored by purchase restore |
| ENT-08 | Simultaneous foreground refresh, purchase and transaction update | Latest authoritative state wins; no transient ad for Plus; no stale state overwrite |
| ENT-09 | Monthly/annual switch | Same benefit level; actual StoreKit billing timing; no duplicate subscriptions |
| ENT-10 | Open advanced feature via direct route/export/background while Free | Same entitlement decision at UI and action boundary; no restricted processing or inaccessible dead end |
| ENT-11 | Downgrade with premium-created records | All original records readable/editable/exportable, no deletion, basic report remains; only new advanced processing gated |
| OFF-01 | Cold launch airplane mode, both tiers | Core manual logging/history/settings work without payment, network, sponsor or account dependency |
| OFF-02 | Verified Plus offline, then expiry/status ambiguity | Local premium work when verified valid; otherwise explain and preserve draft; no ads while unknown; core unaffected |
| OFF-03 | Lookup/AI unavailable mid-entry | Manual recovery; no guessed nutrient/weight; no dropped draft or automatic sensitive retry |
| OFF-04 | Export offline, authentication fails/cancel | No exposure or share on failure; locally authorized export can generate offline; chosen destination may require network |
| OFF-05 | Reconnect/relaunch | Refresh entitlement and explicitly retry allowed lookup; no unconsented queued search; no duplicate entry |

## API, caching and correctness (proposed changes, mocked first)
| ID | Scenario | Expected |
| --- | --- | --- |
| API-01 | No consent / unapproved Release provider | Zero outbound calls; manual fallback |
| API-02 | Submit one new query, two enabled providers | At most one per provider before retry; independent results and provenance |
| API-03 | Same query repeated within approved cache lifetime; concurrent duplicate | Zero calls on valid cache hit, one in-flight per provider/key; expiry revalidates; no cross-provider merge |
| API-04 | One provider 429/503, timeout, malformed JSON, other succeeds | Partial result with honest status; server cooldown/backoff; genuine empty distinguishable |
| API-05 | Revoke/re-enable during network request, delete all during response | No stale response repopulation; transient results invalidated; user-owned saved history not erased by consent revocation |
| API-06 | Photo/voice multiple candidates, duplicate names | Preview terms, limit fan-out, preserve manual alternatives; no raw media or private notes in requests |
| API-07 | OFF serving in ml/cup/piece, ambiguous mass, explicit grams; sodium units | No invented density or conversion; only verified gram basis; unknown stays unknown |
| API-08 | DailyMed selected label version mismatch or stale data | No current-label claim; no interaction safety claim; manual medication logging |
| API-09 | Barcode leading zero, invalid characters / no route | Preserve exact identifier; no bad request; do not advertise feature if unavailable |
| API-10 | Oversized response, redirect, credential leak, shared quota | Reject safely; no secrets/health text in logs; cap and manual recovery |
| API-11 | Reuse saved journal food offline and edit portion | Zero new lookup; provenance/snapshot intact, new record ID, accurate scaling, no mutation to historical entry |

## Advertising eligibility and accessibility (after implementation)
| ID | Scenario | Expected |
| --- | --- | --- |
| AD-01 | Development, no sponsor, unknown or pending entitlement | No card and no empty reserved space |
| AD-02 | Confirmed Free, approved bundled active campaign, cap clear | One labeled card after Today content; no targeting from health or profile |
| AD-03 | Plus purchase/restore/verified grace while ad visible | Remove immediately, no additional ad requests |
| AD-04 | Free multiple sponsors, seeded selection test | All eligible campaigns selectable, expected weights in aggregate; never multiple ads at once |
| AD-05 | Dismiss/re-render/scroll/relaunch same day, clock change | No replacement or repeat beyond cap; conservative on ambiguous state |
| AD-06 | Campaign expired/disabled/invalid; prohibited URL | Hide; no unreviewed destination; no automatic click or redirect |
| AD-07 | All protected views: log, journal, meds, analysis, export, widgets, notifications | No ads, interruption, obstruction or accidental tap |
| AD-08 | VoiceOver on Today; report/dismiss, external link | Ad label first, meaningful accessible title/action, no focus stealing, clear destination, large reachable controls |
| AD-09 | Largest Dynamic Type, dark/light, contrast, reduced motion | Card wraps without clipping, no flashing, clear focus, no required motion, no color-only info |
| AD-10 | Ad info/report controls | Explain no targeting data used; report inappropriate/age-inappropriate content through verified support without requesting health data |
| AD-11 | Network inspection on Free and Plus | Bundled phase no ad-fetch requests, no trackers, identifiers, health data or analytics; sponsor link only explicit user action |
| AD-12 | Future remote manifest signature/expiry/rollback failure | Fail closed; no expired/untrusted creative; no promise instant offline withdrawal (not in initial phase) |

Apple review 2.5.18 requires age-appropriate ads, in-app transparency about targeting, reporting of inappropriate ads and prohibits sensitive-data targeting; HealthKit data never used for advertising. See https://developer.apple.com/app-store/review/guidelines/ and https://developer.apple.com/documentation/healthkit/protecting-user-privacy . No active ad or sponsor. Accessibility is not a paid benefit.

## Final release acceptance areas
- Functional: all five tabs, every create/edit/delete workflow, calendar/date boundaries, units, nil vs zero, duplicates, partial data, historical values and large dataset.
- Analytical: run deterministic food, compound, medication, portion/preparation, nutrient and adjustment fixtures; counts/denominators and limitations; no diagnosis, treatment/safety inference, or false tolerance. Clinical review independent.
- Data durability and migration: disposable fixtures, upgrade/legacy, failure/retry, file protection and backup exclusion, disk full, relaunch, data erase and race cases. Do not imply external Apple/export copies erased.
- Security/privacy: final signed archive, manifest, entitlement configuration, network audit, provider approvals/consent, no tracking, no secret in logs, authentication, full export categories and deletion. Review collected-data questionnaire and retention. No approval claim from source.
- Accessibility: VoiceOver/Voice Control, Dynamic Type, contrast, dark/light, color-independent labels, Reduce Motion, external keyboard/Switch Control where applicable; chart summaries, molecule diagrams and reports; website keyboard and text zoom. Verify actual features before App Store accessibility labels.
- Device/performance: compatible physical hardware camera/microphone/AI availability, Apple Health and permission denial/revoke, background/reconnect, memory/battery responsiveness, offline, IPv6-only network. Measure cold launch and key workflows on named devices rather than assert thresholds from source.
- Commerce: all ENT/OFF/AD cases, accurate localized pricing, cancellation/restore and ongoing benefits, no paywall on data rights, no charges in test.
- Launch: final name, operator/contact/host, published HTTPS privacy/support/terms/methodology, sponsor/provider contracts, App Store screenshots from tested synthetic build, clinical/regulatory and data licensing review, App Review notes and final disclosures.
- Post-release: documented rollback/disable path, incident intake, support mailbox verification and defect severity response, versioned release notes. No real user data in public issues.

## Evidence and triage
Record case ID, test mode/config, commit/build, hardware/OS, setup/fixture, steps, expected/actual, PASS/FAIL/BLOCKED/NOT RUN/N/A with reason, evidence location (private for logs), severity, issue/retest. P0: data loss/exposure, unsafe medical claim or unusable launch. P1: core failure, invalid calculations, entitlement/charge error or inaccessible essential workflow. P2 nonblocking; P3 cosmetic. No unresolved P0/P1 release blockers; each exception requires documented owner review, never waive a safety/privacy failure or claim unsupported features. Re-run impacted regressions on exact release candidate. Passing source preflight does not equal passing these cases.

Cross-references: [FEATURE_ENTITLEMENTS.md](FEATURE_ENTITLEMENTS.md), [API_OFFLINE_AUDIT.md](API_OFFLINE_AUDIT.md), [SPONSORSHIP_ARCHITECTURE.md](SPONSORSHIP_ARCHITECTURE.md), [FIRST_TEST_SESSION.md](FIRST_TEST_SESSION.md), [REVIEW_AND_ACCESSIBILITY.md](REVIEW_AND_ACCESSIBILITY.md), [VALIDATION.md](VALIDATION.md).
