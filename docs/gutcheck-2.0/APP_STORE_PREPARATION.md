# GutCheck — App Store preparation (December 17, 2026)

## Website
Static public-facing pages are prepared in docs/ on gutcheck-2.0. No scripts, forms, tracking or payment processing. The pages describe the pre-release app; they do not claim availability. Support uses gutcheckapp@protonmail.com; confirm mailbox access and response process before launch.

For an optional pre-release preview only, the repository owner can configure GitHub Pages. Prefer a site-only publishing source; publishing the whole /docs directory also exposes internal development documents. Commercial hosting remains a separate decision. Verify HTTPS and open each page on iPhone without signing in:
- https://eyemnaughtreal.github.io/GutCheck/
- https://eyemnaughtreal.github.io/GutCheck/privacy.html
- https://eyemnaughtreal.github.io/GutCheck/support.html
- https://eyemnaughtreal.github.io/GutCheck/terms.html
- https://eyemnaughtreal.github.io/GutCheck/methodology.html

These are intended URLs, not verified deployed URLs. Keep publishing source stable when merging; consider a dedicated site-only publishing branch in the same repository later. Repository source and website publication are distinct. No separate repo or custom domain is required for a pre-release preview. Do not assume GitHub Pages permits live commercial checkout.

## Draft store metadata (review against actual tested features)
- Name: GutCheck (availability not verified)
- Subtitle: Digestive Health Journal
- Category candidate: Health & Fitness; confirm medical positioning and actual category.
- Keywords draft: digestion,food,symptoms,bowel,medication,ingredients,nutrition,journal
- Description: GutCheck helps you record meals, ingredients, digestive symptoms, bowel movements and medication doses in one journal. Review descriptive associations in your recorded history, explore possible compound exposures and nutrient-data coverage, and share selected observations with a healthcare professional. GutCheck is designed around local journal storage and optional sharing. It does not diagnose conditions or determine whether a food or medication is safe for you.
- Review notes draft: No GutCheck account is required. Describe optional HealthKit permissions, on-device AI availability and manual fallback, food/label lookups, local export and deletion. Provide test instructions once build is verified. No live subscriptions in current build.

## Before paying for enrollment
- [x] Draft public privacy policy, support and informational website.
- [ ] Owner enables Pages, verifies all links and support mailbox; review and finalize policy against tested data flows.
- [ ] Initial PrivacyInfo.xcprivacy is now committed (UserDefaults CA92.1 and FileTimestamp C617.1); verify archive packaging and finish collection/required-reason review before release.
- [ ] HealthKit access narrowed, inferred symptom writes disabled and backup exclusion added to local journal files. Verify iOS behavior, legacy files, accurate write/edit/delete behavior, purpose strings, release entitlement/provisioning and permissions under guideline 5.1.3.
- [ ] Test actual data deletion, network traffic, permissions, no tracking, privacy labels and local retention; verify support email handling.
- [ ] Clinical and regulatory review of descriptive associations, medication labels, nutrient claims and medical disclaimers; document methodology and sources under guideline 1.4.1. Do not claim diagnosis, treatment, regulatory clearance or comprehensive interaction screening.
- [ ] Verify app icon, name/trademark/content rights and food database licensing/attribution, including Open Food Facts; create screenshots from actual app after build.
- [ ] Compile and test with compatible Xcode 27/iOS 27 simulator, then hardware; verify migration, accessibility, crash-free behavior.
- [ ] Determine export-compliance answers (CryptoKit, HTTPS, keychain) and privacy questionnaire based on actual functionality and providers. Do not predeclare exemptions or No Data Collected.
- [ ] Decide individual vs organization enrollment: individual legal name displays as seller; qualifying organization needs legal entity and D-U-N-S. Confirm intended distribution countries and EU DSA trader status (traders distributing in EU provide verified public address/phone/email; reviewer phone is separate).

## After enrollment
- [ ] Apple Developer Program USD 99/year; verify identity and agreements.
- [ ] Register/confirm bundle identifier, capabilities, signing team, provisioning; create App Store Connect record, select category, age rating and regions.
- [ ] Fill required metadata, copyright, support and privacy URLs, privacy labels, export compliance, content rights and DSA declaration.
- [ ] Upload archive and run TestFlight; collect feedback.
- [ ] Capture accurate required screenshots for supported device families. App previews optional.
- [ ] If monetizing, paid-app agreement, tax/banking, approved subscription products, terms, sandbox purchase/restore and review. Do not enable until verified.
- [ ] Enter private App Review contact name, phone and email, reviewer notes, and any required regulatory documentation. Submit selected build for review; use manual release if desired.

## Official references
- https://developer.apple.com/app-store/review/guidelines/
- https://developer.apple.com/app-store/app-privacy-details/
- https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api
- https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information
- https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/
- https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance/
- https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/
- https://developer.apple.com/programs/enroll/
- https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site

This is a preparation checklist, not legal advice or an approval guarantee. Verify current Apple rules again at submission.

## Current privacy remediation

See [privacy and compliance review](PRIVACY_COMPLIANCE.md) for source-level changes, unresolved provider retention, and mandatory device/metadata checks. Public and in-app privacy policy currently version 2.5 (2.4 was the previous copy review). Publication is still pending.

## Additional release preparation

See [release compliance supporting material](RELEASE_COMPLIANCE.md). Public [terms](../terms.html) and [methodology](../methodology.html) pages and in-app attribution are prepared. Owner review of legal-entity enrollment under 5.1.1(ix), OFF database licensing/API usage form, external retention, clinical and encryption classification remain submission gates. Website deployment, manifest completion and iOS validation still pending. No developer membership or external account has been created.

## Name clearance and consent review

- Independently revocable external lookup consent, default-off, is committed; see PRIVACY_COMPLIANCE.md. Verify actual network traffic and opt-out paths on iOS. Final privacy label remains pending provider-specific retention and usage evidence.
- Preliminary US App Store name search on December 17, 2026 identified two relevant existing listings: [GutCheck - Food/Symptom Diary](https://apps.apple.com/us/app/gutcheck-food-symptom-diary/id6758055843) and [Gut Check: Easy IBS Tracking](https://apps.apple.com/us/app/gut-check-easy-ibs-tracking/id6741740683). The product name is not cleared; no conclusion about infringement or registration priority. Perform a comprehensive [USPTO clearance search](https://www.uspto.gov/trademarks/search/comprehensive-clearance-search-similar-trademarks), common-law and intended storefront checks; consider qualified trademark advice. Owner decision required before renaming, registering marks or investing in branding. Repository and app name unchanged.

## Owner decision and release preparation

Owner confirmed that GutCheck remains the development name and will be replaced before submission. See [name-neutral store metadata and rebrand checklist](STORE_METADATA.md). Apple's current Regulated Medical Devices declaration requirements must be assessed for intended categories, medical content and storefronts. Do not assume that a personal journal is exempt or that it is a regulated medical device.

Portable checks: `bash scripts/test-core-models.sh` now includes separate provider-consent assertions. `python3 scripts/check-privacy-source.py` checks initial manifest structure, matching policy versions and local website links; it is not an archive or compliance validator. Do not treat success as clearance to submit. Verify all actual data flows, final name, published pages, provider rights/retention and required declarations first.

## Review and accessibility handoff

See [App Review, accessibility and security test handoff](REVIEW_AND_ACCESSIBILITY.md) for draft reviewer instructions and test cases. No accessibility label or regulatory classification has been finalized. Local erasure, key rotation, reminder ownership and snapshot race fixes are source changes requiring iOS verification.

## Consumer health privacy and provider approval

See [consumer health compliance worksheet](CONSUMER_HEALTH_COMPLIANCE.md). US distribution remains a planning assumption. Review actual state and federal requirements and consumer rights procedures before launch. External providers require explicit build-level approval in addition to user opt-in; no provider is approved in Release by default. Resolve retention, protection and licensing before adding providers or finalizing the privacy manifest/label. Provider inquiry drafts are prepared, not sent.

## Website copy review — December 17, 2026

Historical copy review: Privacy policy 2.4 clarified build-level provider approval, local retention, and a contact path for privacy requests. The support page now covers offline entry, Apple Health, deletion/recovery and privacy/security inquiries. Supplemental terms v1.0 draft clarify accuracy limitations, provider availability and consumer rights; Apple standard EULA remains the planned license. All are pre-release and not legally approved. Confirm mailbox operation, operator identity, actual retention and rights procedures, applicable separate consumer-health notices and the final name before distribution. Public website deployment is not verified. Publishing from /docs also exposes the project documentation in that folder; consider a site-only publishing branch before launch. Verify pages without authentication on mobile, all links, and then configure the published privacy/support URLs in the app and App Store Connect. Do not enter an unverified URL or claim that publishing alone completes compliance.

## Product website and monetization proposal

The homepage now includes a responsive feature overview and proposed Free/Plus comparison. Proposed US price: $4.99/month or $49.99/year; not finalized, configured or offered for sale. No checkout, tracking, payment account, paywall or subscription activation has been added. Basic journal, access, deletion and export remain available; final tier allocations, capabilities, provider approvals and localized prices require validation. StoreKit is the recommended initial channel; current manager supports configured products, verified entitlements and restore, but no live products or feature gates are enabled. Configure App Store Connect agreements, tax/banking, Small Business Program eligibility, a subscription group with monthly/annual products, benefits, terms, upgrade/downgrade, and sandbox testing before launch.

A future website checkout requires separate approval and storefront-specific Apple rules review (3.1.1(a), 3.1.2, 3.1.3), processor terms, tax/refunds, verified payment webhooks, a minimal billing-only identity and entitlement service, restore across devices, revocation and cancellation, duplicate-subscription prevention, and updated privacy/terms. Do not transmit health journals to billing systems. US external purchase links are permitted under the current review guidelines without the regional entitlement, but do not assume every storefront or transaction is commission-free; verify applicable agreement and law at launch. A static site alone cannot securely grant paid access. GitHub Pages restricts sites primarily facilitating commerce; retain source in this repo but choose a suitable commercial host before live checkout. No hosting or payment account created. See https://developer.apple.com/app-store/review/guidelines/ and https://docs.github.com/en/site-policy/github-terms/github-terms-for-additional-products-and-features.

## Approved hybrid monetization direction — December 17, 2026

Owner accepted a Free tier with limited non-personalized sponsored cards and an ad-free Plus tier. See [advertising design and release gates](ADVERTISING_PLAN.md). Proposed pricing remains $4.99/month or $49.99/year; not configured for purchase. No ad network, tracking, billing integration or live advertising is authorized by this decision alone. Keep development features unlocked and ads disabled. Update the final privacy policy, manifest, consumer-health assessment and App Store disclosures against actual implementation before activation.

## Commercial readiness specification

Detailed proposed Free/Plus allocation, entitlement lifecycle and offline behavior: [FEATURE_ENTITLEMENTS.md](FEATURE_ENTITLEMENTS.md). Provider and caching source findings: [API_OFFLINE_AUDIT.md](API_OFFLINE_AUDIT.md). Pre-release tests: [COMMERCIAL_QA.md](COMMERCIAL_QA.md). All commercial runtime work remains gated on baseline iOS validation and owner review; product website comparison is a pre-release proposal, not a feature guarantee.

See [seasonal pricing](SEASONAL_PRICING.md) for the owner-selected $39.99 seasonal annual offer, proposed first-year duration, renewal terms and pending tests. No live offer configured.
