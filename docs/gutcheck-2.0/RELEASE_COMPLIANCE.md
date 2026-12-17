# GutCheck — release compliance supporting material

December 17, 2026. Source review, not legal or medical advice or App Review approval. Maintain this file with the release candidate.

## Medical intended use and reviewer notes

GutCheck is a user-controlled personal digestive health journal and descriptive observation tool. It has no clinical account, clinical decision service, diagnosis, allergy clearance, treatment recommendation, dosage calculator, interaction checker or research program. It does not advertise that it can clinically measure weight or nutrients with a camera. AI suggestions and data-source matches require user review. See public docs/methodology.html and in-app Settings → About GutCheck → Methodology, sources and terms. The methods document describes the committed calculators, not measured diagnostic accuracy.

Suggested reviewer notes: use manual logging without granting optional permissions or an account. Record synthetic meals and timed digestive reports, choose an observation window in Nutrition, and inspect recorded counts and limitations. Record a medication dose separately from the listed medication. Open DailyMed only with a deliberately entered medication name. Export a synthetic report after device-owner authentication; verify selected fields and notes. No purchase products are enabled. Confirm exact navigation, hardware requirements and demo instructions after testing.

FDA's device-software guidance distinguishes recording/organizing information and certain lower-risk self-management functions from diagnostic and treatment functions. GutCheck's compound and medication interpretations warrant a function-by-function regulatory review. A disclaimer alone does not determine device status. Do not claim FDA approval, exemption or enforcement discretion without a documented assessment. Review equivalent requirements for each intended storefront. No human-subject research is planned; if that changes, consent and independent ethics review require separate work.

Clinical review gate: verify all active screens and copy, scientific references, exact-match catalog definitions, timing/count examples, duplicate/missing data, historical inferred ingredients, label identity/version and parsing, medication amount units, cross-contact caveats, nutrient units and source/portion accuracy. Verify error/unknown states and manual fallback. Test only synthetic journal data in CI. Do not upload personal medical information or use real patient records for public bug reports.

## Third-party data rights and attribution

USDA FoodData Central: public domain/CC0; source credit requested. The app now stores optional provider identity and provider record ID for newly selected food records. The old search view and shared conversion path have both been updated. Serving sizes in non-gram units no longer assume a density of 1 g/mL on the USDA path; use a source-published gram basis. Verify equivalent Open Food Facts units separately.

Open Food Facts: ODbL 1.0 database, attribution and share-alike requirements. The app now has source attribution, an app/version/support email User-Agent, a conservative seven-second shared request cooldown and separate provider records in searches. No product edits or photo uploads to OFF are intended. The API docs currently specify separate read and search rate limits, advise staging for tests, and request an API usage form. Fill the form using the owner's contact information before distribution; use synthetic/stubbed requests for automated tests. The current production client does not target staging; any live test needs a deliberately configured staging client or approved limited use.

Do not merge OFF ingredients into USDA records based on similar names. Legacy enrichment now leaves recorded ingredients unchanged; users must verify or supply ingredients. Audit existing historical inferred ingredient records without rewriting or discarding them silently. Verify that provider metadata persists through barcode/photo/voice, serving edits, recent items, local persistence, migration and exports. Older entries remain unknown rather than inferred. In-app and web credit is prepared, but review whether storing/exporting OFF-derived product data with other sources constitutes a derivative database; resolve share-alike obligations with OFF or qualified counsel, and obtain any required authorization. Never publish users' health histories. If licensing cannot be resolved, restrict or remove OFF features before release. Check provider image/label/trademark terms separately; avoid using their logos as endorsements.

DailyMed: NLM displays company-submitted drug labeling. Link original official label and identify its product and version; no blanket claim that all underlying company content is public domain or FDA-approved. Verify permission for any reproduced label text, product images or graphics, and original source copyright/terms before distribution. Do not use label extraction to establish drug interaction safety.

API credentials: USDA key embedded in a shipped binary is extractable even if Secrets.swift is gitignored. Confirm USDA terms and quota, establish a production key/rotation plan and never commit credentials. If a proxy is proposed, assess the additional privacy obligations first. Do not use a user's personal information to create provider accounts without authorization.

## Encryption export compliance worksheet

Source inspection identifies CryptoKit AES-GCM for local private files, Security/Keychain and system random bytes for the key, Apple Data Protection, LocalAuthentication for exports, and HTTPS through URLSession. The checked Package.resolved contains zero pins. Audit the final linked binary and any dependencies for other cryptography, including old code. Apple's export documentation table says apps limited to OS-provided crypto generally do not need App Store Connect encryption documentation. This is a candidate classification, not a legal conclusion. AES-GCM used through Apple CryptoKit is OS-provided; the app does use encryption and must answer the questions accurately.

Do not set ITSAppUsesNonExemptEncryption to NO yet. After developer reviews the exact final functionality and US/export/import requirements for the selected countries, if confirmed exempt, set the boolean to false in the release Info.plist and verify in the archive. Otherwise follow the documentation/classification process requested by Apple. Retain the decision and date privately. Check any reporting, destination-specific or French requirements with qualified advice if applicable.

## Terms and public pages

Use Apple's standard EULA as the planned default (no custom EULA needed unless owner elects one). Supplemental terms and methodology webpages are drafted, and Settings links the standard EULA, source information and support. No purchases activated; review final subscription duration, localized price, renewal/cancellation, restore, privacy URL and terms link when configured. Publish and test HTTPS for all pages; replace pre-release notices only after the final tested features are known. Include the actual published privacy link in the app before submission; local policy text alone is not a substitute for the required URL.

## Sensitive-data app enrollment — resolve before paying Apple

Apple guideline 5.1.1(ix) says highly regulated services (including healthcare) or apps requiring sensitive user information should be submitted by a legal entity providing the services, not an individual. GutCheck is a personal journal, not a healthcare provider, but handles sensitive data and uses HealthKit. The guideline may apply; don't assume individual enrollment will be accepted. Seek Apple App Review/enrollment clarification before paying, and obtain qualified advice on whether to form a qualifying legal entity. Individual/sole proprietor enrollment normally displays the individual's legal name; organization enrollment requires the qualifying entity and verification, often a D-U-N-S number. No entity, developer membership, trademark or provider account created by this work. Distribution regions remain owner decisions.

## Security incident and privacy rights preparation

Evaluate FTC Health Breach Notification Rule applicability (16 CFR 318) and state consumer-health/privacy/breach laws against final data flows. The 2024 amended rule expressly covers relevant health apps; local-only storage does not automatically establish an exemption. Do not advertise HIPAA compliance. Verify whether any provider is retaining identifiable searches, whether it meets Apple's protection requirements, and whether consent/revocation is adequate.

Draft incident response: promptly acknowledge security reports at the existing support mailbox; do not request journal data unless strictly necessary and through a separately approved secure process. Preserve relevant sanitized evidence privately, identify affected versions and data flows, contain exposure (including credential rotation and pausing affected release/functionality), obtain legal/security assistance, determine applicable notification recipients/deadlines, notify as legally required, fix/test and document lessons. Keep a private incident log, not GitHub. No real incident is alleged. Owner must confirm responsible contact, mailbox access, retention/deletion practice and escalation process before launch.

## Official references

- https://developer.apple.com/app-store/review/guidelines/ (1.4.1, 1.5, 5.1.1, 5.1.3, 5.2.2)
- https://developer.apple.com/help/app-review/before-submitting-for-review/complete-review
- https://developer.apple.com/help/app-store-connect/reference/app-information/export-compliance-documentation-for-encryption
- https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption
- https://developer.apple.com/help/app-store-connect/manage-app-information/provide-a-custom-license-agreement
- https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
- https://fdc.nal.usda.gov/api-guide/
- https://support.openfoodfacts.org/help/en-gb/12-api-data-reuse/94-are-there-conditions-to-use-the-api
- https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/
- https://opendatacommons.org/licenses/odbl/1-0/
- https://dailymed.nlm.nih.gov/dailymed/about-dailymed.cfm
- https://www.nlm.nih.gov/web_policies.html
- https://www.fda.gov/medical-devices/digital-health-center-excellence/device-software-functions-including-mobile-medical-applications
- https://www.ftc.gov/legal-library/browse/rules/health-breach-notification-rule

No iOS tests have run for these source changes. Verify the compiled release before making any compliance, accuracy, privacy or licensing declaration.

## Current commercial direction

Free with limited non-personalized sponsored cards and ad-free Plus is approved as a design direction only. No live ads, tracking SDKs, billing or premium gate. Review applicable advertising rules, sponsor contracts, actual privacy flows and age rating before activation; see ADVERTISING_PLAN.md. Website and in-app privacy policy are version 2.5. Public page publication and final operator identity are pending. Release uses the dedicated minimal HealthKit entitlement file; actual archive signing still needs testing.
