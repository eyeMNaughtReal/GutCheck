# US Plus pricing and referral rewards

Owner decision, December 17, 2026: replace seasonal promotions entirely with a year-round referral program. Free remains free, Plus monthly $4.99, standard annual $49.99, qualified referred customer's first annual period $39.99. A referring customer earns one $10 annual membership discount after their initial qualifying referral. No stacking or repeat referrer rewards proposed; confirm final program terms before launch. The previously proposed seasonal promotions are superseded.

| Plan | US price | Terms |
| --- | --- | --- |
| Free | $0 | Core features; planned limited sponsorships |
| Plus monthly | $4.99 | Monthly renewal |
| Plus annual | $49.99 | Annual renewal |
| Referred new customer | $39.99 | First annual period, then standard annual renewal unless canceled |
| Referrer reward | $39.99 | One discounted annual period after first qualified referral, then standard renewal |

The intended benefit is $10 per person. If the referrer already paid $49.99, the owner prefers a $10 credit or refund. Recommended Apple-compatible equivalent: a $10 discount on the next eligible annual charge (not cash, not an App Store balance credit). Exact offer application timing must be verified in StoreKit sandbox. Apple decides refund requests; no developer-controlled guaranteed partial refund to original Apple payment method. Immediate reimbursement via another channel is not approved or implemented; evaluate Apple terms, accounting, fraud and privacy implications before any such promise. No automatic cancellation or repurchase.

## Proposed qualifying rules
- Referred customer redeems an eligible first-year annual offer and completes a verified paid purchase; mere install, link click, pending or failed transaction does not qualify.
- Award referrer once for the first qualifying referral; no repeat $10 reward, self-referral or duplicate claims. Additional referrals may benefit eligible new customers without another referrer reward. Define treatment of Free, monthly and previously subscribed referrers before launch; proposed one-time annual offer if eligible. No retroactive stacking.
- Recommend confirming purchase and refund/revocation status before issuing reward, with a documented qualification/hold period to be finalized. Do not take back journal access or manipulate entitlement to claw back a reward.
- Both parties must receive clear upfront price, offer duration, eligibility and renewal terms from Apple. No promise of immediate refund. No referral reward for reviews or ratings.

## Implementation feasibility and privacy
Apple supports subscription offer codes for peer-to-peer referral programs; the developer is responsible for rewarding referrers. Use separately configured annual offers for eligible new customers and eligible referrers, same subscription group and benefit level. Apple determines actual eligibility, pricing and redemption; verify exact $39.99 US price point and one-year pay-up-front offer. Generic offer codes alone do not establish a verified referrer-to-purchase relationship or enforce a lifetime reward across installations. Reliable attribution, one-time claims and purchase/refund reconciliation require a separate reviewed mechanism using verified Apple transaction evidence, potentially minimal commerce-only service or controlled manual pilot. Evaluate implementation privately; no infrastructure authorized or selected here. No mandatory account for core journal; participation voluntary; no journal, symptoms, meals, medication, health data, contact upload or tracking in referral records or shared links. Revisit privacy disclosures and retention/deletion before launch. No referral service, code, signed offer keys, payment, App Store Connect configuration or deployment yet.

## Acceptance cases (not run)
REF-01: Eligible new subscriber redeems referral, pays $39.99 first annual period; renewal at standard $49.99 unless canceled.
REF-02: Qualifying verified purchase grants referrer one reward; pending, failed or unverified purchase grants none.
REF-03: Already-paid annual referrer retains paid term; eligible reward applies to next annual billing per sandbox-confirmed timing, no guaranteed partial refund.
REF-04: Duplicate/self-referral, repeat reward, reinstall, concurrent redemption and refund/revocation cannot produce multiple rewards; no sharing health data.
REF-05: Free/monthly/lapsed referrer eligibility and plan-change timing confirmed before marketing; no duplicate charges or stacked offers.
REF-06: Offer expiry, unavailable price, offline and lost verification fail safely; core journal unchanged; accessible localized price, renewal and redemption messaging.
REF-07: Verified paid status remains separate from referral attribution; no ads for Plus; no journal data retained by referral infrastructure; erase/retention and security review.

Official Apple references: https://developer.apple.com/app-store/subscriptions/ ; https://developer.apple.com/help/app-store-connect/manage-subscriptions/set-up-subscription-offer-codes ; https://developer.apple.com/documentation/storekit/transaction/beginrefundrequest(in:) . Recheck before implementation. No live offer or expense incurred.
