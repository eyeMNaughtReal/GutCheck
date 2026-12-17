# US Plus pricing and referral rewards

Owner decision, December 17, 2026: replace seasonal promotions entirely with a year-round referral program. Free remains free, Plus monthly $4.99, standard annual $49.99, qualified referred customer's first annual period $39.99. A referring annual Plus customer earns one $10 discount toward their next annual renewal after their initial qualifying referral, provided they continue their annual membership. No cash payout or refund. No stacking or repeat referrer rewards proposed; confirm final program terms before launch. The previously proposed seasonal promotions are superseded.

| Plan | US price | Terms |
| --- | --- | --- |
| Free | $0 | Core features; planned limited sponsorships |
| Plus monthly | $4.99 | Monthly renewal |
| Plus annual | $49.99 | Annual renewal |
| Referred new customer | $39.99 | First annual period, then standard annual renewal unless canceled |
| Referrer reward | $39.99 | Next eligible annual renewal after first qualified referral, then standard renewal |

Owner revision: the referrer's reward is a one-time discount on the next annual renewal, not a refund, cash payout or App Store balance credit. An already-paid $49.99 annual term remains unchanged. When a verified qualifying annual referral is recorded, mark the reward earned for the referrer's next eligible annual renewal. If they continue annual membership and the offer is successfully redeemed, that renewal costs $39.99 at the current US price; subsequent renewals revert to $49.99. Do not mark the reward used until verified discounted renewal. If they do not renew, no payout is due. Treatment of lapse, resubscription or a change to monthly remains to be finalized; do not guarantee a reward after a lapse. No automatic cancellation or repurchase. Validate Apple offer eligibility, redemption and billing timing in sandbox before advertising automatic application.

## Proposed qualifying rules
- Owner clarification: the referral discount applies only to annual subscriptions. A referred user can remain on Free or subscribe monthly without earning the referrer any reward. Keep attribution pending until that same referred customer completes their first qualifying verified paid annual purchase, even if they convert later. No reward for signup, install, free usage, monthly billing, trial, pending, failed or unverified purchase. Preserve attribution across the conversion subject to a reviewed commerce-only identity and retention mechanism; no arbitrary expiration specified by owner. Verify Apple offer eligibility for a later annual conversion before promising $39.99 at checkout; do not deny the referrer an earned reward solely because the customer previously used Free or monthly.
- Award referrer once for the first qualifying referral; no repeat $10 reward, self-referral or duplicate claims. Additional referrals may benefit eligible new customers without another referrer reward. Define treatment of Free, monthly and previously subscribed referrers before launch; proposed one-time annual offer if eligible. No retroactive stacking.
- Recommend confirming purchase and refund/revocation status before issuing reward, with a documented qualification/hold period to be finalized. Do not take back journal access or manipulate entitlement to claw back a reward.
- Both parties must receive clear upfront price, offer duration, eligibility and renewal terms from Apple. No cash refund or payout for referral rewards. No referral reward for reviews or ratings.

## Implementation feasibility and privacy
Apple supports subscription offer codes for peer-to-peer referral programs; the developer is responsible for rewarding referrers. Use separately configured annual offers for eligible new customers and eligible referrers, same subscription group and benefit level. Apple determines actual eligibility, pricing and redemption; verify exact $39.99 US price point and one-year pay-up-front offer. Generic offer codes alone do not establish a verified referrer-to-purchase relationship or enforce a lifetime reward across installations. Reliable attribution, one-time claims and purchase/refund reconciliation require a separate reviewed mechanism using verified Apple transaction evidence, potentially minimal commerce-only service or controlled manual pilot. Evaluate implementation privately; no infrastructure authorized or selected here. No mandatory account for core journal; participation voluntary; no journal, symptoms, meals, medication, health data, contact upload or tracking in referral records or shared links. Revisit privacy disclosures and retention/deletion before launch. No referral service, code, signed offer keys, payment, App Store Connect configuration or deployment yet.

## Acceptance cases (not run)
REF-01: Eligible new subscriber redeems referral, pays $39.99 first annual period; renewal at standard $49.99 unless canceled.
REF-02: Qualifying verified annual purchase earns referrer one $10 reward; free usage, monthly payments, pending, failed or unverified purchases grant none.
REF-08: Referred customer uses Free for months, then purchases annual; original attribution survives and first qualifying verified annual purchase earns one reward.
REF-09: Referred customer uses monthly before switching to annual; monthly transactions earn nothing, actual paid annual conversion earns one reward, including deferred switch timing.
REF-10: Already-paid annual referrer, delayed conversion: reward earned once, awaiting next eligible annual renewal, then redeemed only on verified discounted transaction; no refund, cash settlement or false redemption confirmation.
REF-11: Referrer chooses not to renew: no cash payout, no change to current paid term or journal access; lapse and plan-change eligibility handled under finalized terms.
REF-12: Following the discounted renewal, subsequent annual renewal returns to standard price; repeated referrals do not stack or create another reward.
REF-03: Already-paid annual referrer retains paid term; next eligible annual renewal is discounted to $39.99 per sandbox-confirmed offer timing; no refund.
REF-04: Duplicate/self-referral, repeat reward, reinstall, concurrent redemption and refund/revocation cannot produce multiple rewards; no sharing health data.
REF-05: Free/monthly/lapsed referrer eligibility and plan-change timing confirmed before marketing; no duplicate charges or stacked offers.
REF-06: Offer expiry, unavailable price, offline and lost verification fail safely; core journal unchanged; accessible localized price, renewal and redemption messaging.
REF-07: Verified paid status remains separate from referral attribution; no ads for Plus; no journal data retained by referral infrastructure; erase/retention and security review.

Official Apple references: https://developer.apple.com/app-store/subscriptions/ ; https://developer.apple.com/help/app-store-connect/manage-subscriptions/set-up-subscription-offer-codes . Recheck before implementation. No live offer or expense incurred.
