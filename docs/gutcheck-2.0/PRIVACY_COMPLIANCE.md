# GutCheck 2.0 — Privacy and compliance review

Date: December 17, 2026. Source-level remediation on gutcheck-2.0; not a legal opinion, clinical validation or Apple approval.

## Apple requirements and implementation

- Guideline 5.1.1/5.1.2: public and in-app privacy policy, meaningful permission purposes, data minimization, consent, deletion, accurate data-use disclosures. Public and in-app policy version 2.5, support page and in-app policy are prepared, but deployment and policy review remain pending.
- Guideline 5.1.3: personal health data must not be stored in iCloud and inaccurate HealthKit writes are prohibited. SwiftData explicitly disables CloudKit; its directory and existing SQLite files request backup exclusion, as do private encrypted files and profile images. Legacy SQLite files are marked too. Existing local records are retained on upgrade; no migration or backup deletion is performed without an explicit erase request. Backup exclusion is guidance to the OS, not an absolute guarantee; validate on hardware and test migration. No automatic restore promise.
- Apple Health access is narrowed to optional date of birth, biological sex, height and weight; nutrition and water write permissions. Prior lifestyle/cardiovascular query paths return empty data. New sync/write preferences default off; previously granted system permissions are controlled by the user. Complete usable item coverage is required per nutrient, sodium requires explicit detail, and unknown data are omitted. Inferred bowel-category writes and private note transfer are disabled; future explicit symptom export requires validated category mapping and duplicate/edit/delete behavior.
- App-owned health journal data are no longer added to Spotlight. Startup requests removal of older searchable items. Explicit local deletion also clears derived caches, encrypted files, profile images, legacy SQLite files and local HealthKit snapshot/preferences. Copies held by Apple Health, Apple Reminders, Photos, previous backups or report recipients are outside this deletion; verify actual behavior and UI error handling. Deletion is not a forensic secure-erasure claim.
- Food lookups use ephemeral HTTPS sessions, allowlisted hosts, no persistent cookie/cache/credential storage, no redirects and encoded parameters. DailyMed already uses an ephemeral session. Device-local transport settings cannot control providers' logging. Legacy remote profile-image retrieval is disabled.
- Updated purpose strings for photo, microphone, health and authentication; added photo-add and Face ID descriptions. Verify permission requests, denial and revocation on hardware. Audit all remaining location, speech, photo and reminder call paths; no new location functionality planned.
- Guideline 1.4.1: document analytical methodology and sources; descriptive counts do not diagnose allergy, predict food safety, estimate medication interactions or establish deficiency. Medical review and any regional regulatory-status obligations remain release gates.

## Required-reason privacy manifest (initial)

GutCheck/GutCheck/PrivacyInfo.xcprivacy declares UserDefaults (CA92.1: app-owned preferences) and FileTimestamp (C617.1: app-container metadata, including store size from LocalStorageSettingsView). No tracking code has been identified in the sampled source. Code search on main was used as a supplementary check, not an exhaustive audit of the development branch. Verify target resource membership in Xcode, archive privacy report, all actual required-reason APIs (including linked SDKs), and absence of tracking. The collected-data section is deliberately not finalized; this manifest is not a declaration that no data are collected. Resolve external retention/collection review before uploading a release archive.

## Draft App Store privacy questionnaire

Apple distinguishes local processing from collection that retains data off-device beyond servicing the request. Review actual transmitted fields and each provider's API-specific retention before answering:
- Local journal, profile, symptoms, medication records, restrictions, analysis and report generation: designed for local processing, no GutCheck journal server. Test actual network traces.
- USDA and Open Food Facts: food/search terms, barcodes where applicable, IP and request metadata; USDA app credential. External logging/retention and linkage need verification. USDA publishes API and website policies but API-specific retention is not established by those alone.
- DailyMed: voluntarily submitted medication name, selected public label identifier, IP/request metadata. NLM's web policy describes search logs; DailyMed API-specific retention and linkage need verification. Medication searches can reveal health interests.
- Speech/photo/AI: verify local processing and model downloads; food names may leave device during lookups. No raw photo/audio transfer observed in sampled paths; confirm actual network requests and permissions.
- Apple Health, Reminders, Photos, purchases: user-controlled services; review developer access, disclosures and configuration. StoreKit disabled. The owner approved limited, non-personalized sponsorships in Free and ad-free Plus; no advertising or tracking SDK is implemented or active. See ADVERTISING_PLAN.md.
- Support: email via user's mail app; support correspondence may include email and voluntarily submitted details. Verify actual retention and deletion practices; request no health attachments.
- Export: locally generated, authenticated; user directs sharing. Verify no hidden transfer and no unselected categories.
Potential disclosures if retained by a provider include Search History, Health, Other User Content, and relevant request metadata; linkage and purpose must reflect actual facts. Do not select “Data Not Collected” based only on a local journal architecture.

## Release gate checklist

- [ ] Build and verify manifest resource packaging, privacy report and all accessed API categories.
- [ ] Validate new and upgraded app storage, backup flags, WAL/SHM files, private files, legacy files, photos, cached data, no CloudKit, device lock and error states.
- [ ] Test erase-all on disposable fixtures (including legacy copies and Spotlight); validate Apple Health/Reminders/Photos/export boundaries, notification cleanup and no repopulation after erase.
- [ ] Test optional Apple Health profile and write permissions with synthetic data; check complete nutrients, sodium provenance, explicit zero, duplicate saves, edits/deletions and revoked authorization. Confirm no inferred symptoms are exported.
- [ ] Verify all network hosts, query payloads, model/asset downloads, logs, URL caching and actual external provider retention; complete data-use declarations and App Store questionnaire. Test offline/manual fallback and user-facing disclosure/consent at lookup entry points.
- [ ] Verify policy URL and support URL after website publication, support mailbox access, finalized retention practices and contact information.
- [ ] Review medical accuracy/methodology and public claims; assess applicable consumer health privacy laws and breach-notification obligations, export compliance, regional medical-device status, and database attribution/license requirements. No HIPAA or regulatory certification claims.
- [ ] Validate archive, device tests and App Review metadata before release.

## Sources

- https://developer.apple.com/app-store/review/guidelines/
- https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup
- https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api
- https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype
- https://developer.apple.com/app-store/app-privacy-details/
- https://developer.apple.com/health-fitness/
- https://www.nlm.nih.gov/web_policies.html
- https://fdc.nal.usda.gov/api-guide/

Recheck the current rules at submission. Do not interpret this review as compliance certification.

## External lookup consent and privacy questionnaire (December 17, 2026)

- Each of USDA, Open Food Facts and DailyMed has its own versioned, default-off UserDefaults setting. Settings exposes the disclosure and controls; links are added to food, photo, voice and medication search screens. Transport checks consent before dispatch and again before returning a response; local erase revokes all. This cannot recall an already dispatched request. Test fresh install, upgrade, consent, revocation, in-flight response handling, barcode and offline/manual fallback on iOS. No external request should be dispatched by these transports when disabled.
- PermissionManager no longer requests location or bulk permissions; camera is optional. Verify all callers, actual first-use flows and purpose strings, and confirm no other location request path exists. Device permissions are still user-controlled. This source review is not exhaustive.
- Exact ExternalLookupConsent.swift blob 7645c1574ebe799901098bd575bc08c8d9d8bfe7 compiled with Swift 6.2.1 on Linux; assertions passed for default denial, provider independence, individual revocation and revoke-all in an isolated UserDefaults suite. Xcode tests were added but not run.
- Privacy label evidence: Apple defines collection in terms of off-device retention beyond servicing the request; opt-in does not by itself exempt collection from disclosure. NLM web policy describes retained web logs and periodic deletion, but DailyMed API-specific retention is not confirmed. USDA FDC API guide describes requests and credentials, not a sufficient retention guarantee. Open Food Facts API documentation and terms do not establish a no-retention guarantee. Direct privacy policy retrieval was blocked in this review. Do not assert Data Not Collected. Seek provider-specific retention, use, linkage and protection confirmation before release; if unresolved, disable the affected integration in the release configuration or conservatively disclose based on verified practices and obtain review.
- Draft provider inquiry: For anonymous read-only API requests from our iOS digestive journal, what search terms, barcode/label identifiers, IP addresses, app credentials and other metadata are logged? How long are they retained beyond serving the request, for what purposes, shared with whom, linked to identities, and available for deletion? What data protection terms cover these requests? No inquiry has been sent.
- Apple sources: https://developer.apple.com/app-store/app-privacy-details/ and https://developer.apple.com/app-store/review/guidelines/ ; provider sources: https://www.nlm.nih.gov/web_policies.html ; https://fdc.nal.usda.gov/api-guide/ ; https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/ .

## Security and deletion follow-up

- Explicit erase now attempts removal of every SwiftData entity, including orphaned owner records and old deletion requests, then verifies all seven entity counts before creating an empty profile. Source readback confirmed the seven schema types each have an erase and empty-count check (LocalUserService blob a55e2f838ca4f3fabcefa13e6bb70f66a7ec1eb8). This is a source consistency check, not an executed deletion test.
- Private-data key rotation now checks Keychain deletion and replacement success. Clear local reminders and notification state, revoke lookups and reset policy acceptance; reject stale HealthKit snapshots after revocation/erase. External Apple Reminders are not erased by local deletion. Apple Reminders synchronization targets only a stored managed-list identifier and marked app-created entries; legacy unmarked reminders may need manual removal. Verify races, partial failures and retry on iOS; no forensic erasure guarantee.
- Storage UI no longer substitutes zero record counts after a read failure. Deletion copy describes external copies accurately. Verify all local caches, journal/repository/export races, notification behavior and actual file/Keychain state using disposable synthetic data.
- See [review and accessibility handoff](REVIEW_AND_ACCESSIBILITY.md) for pending test matrix and draft App Review walkthrough. No Apple-framework code was compiled or tested in this pass.

## Current configuration clarification

Release provider access is default-deny until explicitly approved in build configuration as well as by the user. Release HealthKit uses the dedicated minimal entitlement file; signed archive and provisioning verification are pending. Privacy policy 2.5 describes future ads only, not active collection. Review actual ad design, support practices and any required separate consumer health notice before activation. See [current project status](CURRENT_STATUS.md).
