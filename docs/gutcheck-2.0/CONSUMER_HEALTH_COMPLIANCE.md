# US consumer-health privacy and provider release gates

December 17, 2026. Working name only. US distribution is a planning assumption, not an owner-approved storefront decision. This is a preliminary operational worksheet, not a legal opinion or a finding of compliance.

## Applicable-law review

- FTC Health Breach Notification Rule, 16 CFR Part 318: assess vendor-of-personal-health-records status using the FTC mobile health app tool. The journal combines user-entered records and optional Apple Health information, so the multiple-source capability warrants review. Unauthorized disclosure can be a breach, not just hacking. Local processing and encryption do not automatically exempt an app. Determine actual access to identifiable health data, including provider logs and support messages. No incident is known.
- Florida Statutes 501.171: review reasonable security and disposal, and notification requirements for qualifying personal information. Generally notify affected individuals without unreasonable delay and within 30 days of determination or reason to believe a breach occurred; department notification for 500 or more Florida individuals and exceptions must be checked. Do not assume the longer FTC period displaces a shorter applicable state requirement.
- Washington RCW 19.373: assess territorial scope and definitions even as a small business. If applicable, publish a distinct consumer-health-data privacy policy linked prominently on the homepage; describe collected categories, sources, purposes, sharing categories and third parties, and rights procedures. Review separate sharing consent, necessity exceptions, access, deletion, withdrawal, appeal, processor obligations and sale prohibition/authorization. Generally respond to verified requests within 45 days, with a permitted extension subject to conditions. Washington's AG explains the separate policy must not contain extraneous content.
- Nevada NRS 603A.400–.550: assess scope, exemptions, health-specific privacy policy, access/withdrawal/deletion and appeal, security and processor contracts. Review other states and actual storefronts before distributing nationally. A nationwide US release cannot be cleared using only these examples.
- HIPAA: consumer app status does not itself make the developer a covered entity or business associate. Reassess if providing services on behalf of a covered healthcare entity. No HIPAA certification or business associate relationship asserted.
- FDA: logging and organizing records may fall outside device regulation; the food association, medication context, compound and ingredient alternative features require function-specific review. Avoid patient-specific diagnosis/treatment, allergy clearance, medication adjustments or clinical measurement claims. Use FDA's navigator and qualified assessment before Apple regulated-device declaration.
- Outside US: assess GDPR/UK GDPR, EU/UK device law, and other applicable privacy, consumer and distribution obligations before enabling those storefronts. Do not infer applicability solely from hosting or developer residence.

## Release provider gate

Debug builds permit providers only after explicit per-provider user consent. Non-Debug builds additionally require the provider's exact raw value in a deliberate GutCheckApprovedLookupProviders Info.plist array. No provider is approved or added by this work. USDA, Open Food Facts and DailyMed are therefore blocked in unconfigured Release builds including TestFlight. Manual logging remains the intended fallback. This is a temporary precaution, not a decision to remove these features. Before enabling a provider, record actual API-specific retention, disclosure categories, protection terms, license/attribution, quota and approved purpose; complete matching policy and privacy manifest/label; verify all entry points, payloads and revocation on iOS. User permission alone does not clear these gates. Verify actual Release binary and configuration; a source guard is not a network test. Browser links separately open external services.

## Provider outreach drafts (not sent)

Use the existing app support mailbox after owner approval. Do not include health records, API keys, personal queries or real user identifiers.

USDA: https://fdc.nal.usda.gov/contact/ . Ask about query/IP/app-key retention, purpose, linkage, disclosure, deletion and permitted production mobile key usage/quotas.

Open Food Facts: reuse@openfoodfacts.org (https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/tutorials/get-in-touch-with-openfoodfacts/). Ask about API request logs, barcode/search/IP retention and scan statistics; whether selected product fields in a private journal and user-directed clinician exports alongside separately attributed USDA records require share-alike treatment or additional permission; API usage form and rate limits. Never offer private journals or user health information.

DailyMed: https://dailymed.nlm.nih.gov/dailymed/app-support-web-services.cfm (customer support link). Ask about search-term and label-ID/IP retention, linkage, recipients, and any restrictions on displaying selected label sections with product/version attribution.

Shared inquiry text: We are developing a local-first iOS digestive journal. Optional read-only lookups submit only the search term or public product identifier needed to fulfill a user request. We do not intend to send journal history or profile identifiers. Can you confirm what request data are retained after responding, for how long and why, whether linked to identifiable persons or shared with other parties, what deletion mechanisms and data protection terms apply, and whether our described use is permitted? Please point us to the current API-specific terms or policy. No reply has been received.

## Consumer rights and incident operations (draft; owner must adopt and verify)

Publish a secure request channel using the verified support mailbox; do not ask for medical records, passwords, IDs or full exports by default. Authenticate proportionately without collecting unnecessary sensitive data. Explain local access/export/erase, provider consent withdrawal and external copies. For developer-held support correspondence, identify relevant records, respond and delete when required, subject to lawful retention; assess provider rights and processor obligations, not merely redirect the consumer. Maintain a private request log with receipt date, verified request type, applicable deadline, action, response and appeal outcome; do not store in public GitHub. Develop secure means for any required data transfer. Finalize actual mailbox retention, identity verification, appeal process and authorized decision maker before publication. No claim of a functioning request program yet.

Incident response: contain immediately, preserve minimal evidence privately, record discovery time, affected data/versions/providers and jurisdictions, determine whether identifiable unsecured information was acquired or disclosed without authorization, consult qualified counsel and assess applicable notices. FTC covered events: affected people without unreasonable delay and no later than 60 calendar days; 500 or more affected people, notify FTC concurrently with individual notice; fewer than 500, annual report within 60 calendar days after year end; assess media notice for 500 or more residents of a state or jurisdiction. Use FTC form below and verify all requirements and exceptions at incident time. Apply shorter state deadlines where required. Notify affected users using legally appropriate contact or substitute notice mechanisms; no-account architecture requires planning for cases with no contact information. Do not collect extra user identity merely for hypothetical future notices without review. Document reason for any delay and remediation; test the process using a fictional incident, not real user information.

## Evidence and decision log

Each provider: release status BLOCKED; evidence owner pending; privacy/terms reply pending; actual network verification pending. Separate consumer-health privacy notice must be drafted/reviewed against actual categories, sources, recipients, rights and owner identity before any applicable launch; no public claim of compliance yet. Keep private decisions and actual incidents outside public source repository.

## Official sources

- https://www.ftc.gov/business-guidance/resources/mobile-health-apps-interactive-tool
- https://www.ftc.gov/business-guidance/resources/complying-ftcs-health-breach-notification-rule-0
- https://www.ftc.gov/business-guidance/health-breach-form
- https://www.flsenate.gov/Laws/Statutes/2026/501.171
- https://app.leg.wa.gov/RCW/default.aspx?cite=19.373&full=true
- https://www.atg.wa.gov/protecting-washingtonians-personal-health-data-and-privacy
- https://www.leg.state.nv.us/nrs/nrs-603a.html
- https://www.hhs.gov/hipaa/for-professionals/faq/does-hipaa-require-a-covered-entity-to-enter-into-a-business-associate-agreement.html
- https://www.fda.gov/medical-devices/digital-health-center-excellence/device-software-functions-including-mobile-medical-applications
- https://developer.apple.com/app-store/review/guidelines/

## Planned sponsorships

Owner approved a limited advertising-supported Free tier and ad-free Plus. No active ad SDK, tracking or sponsorship. Prefer static reviewed creative with no health-based targeting or individual tracking; review the actual architecture, applicable law, sponsor terms and revised notices before activation. Current policy v2.5 is a pre-release draft, not a separate consumer-health policy or compliance determination. See ADVERTISING_PLAN.md.
