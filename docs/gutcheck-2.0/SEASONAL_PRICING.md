# US Plus pricing and seasonal offers

Owner decision, December 17, 2026: $4.99 monthly, $49.99 standard annual, $39.99 limited-time annual offer for New Year's, Fourth of July and Black Friday. No live products, offers or sales configured. Seasonal first-year duration and campaign windows below are implementation recommendations, pending final confirmation. No change to Free or Plus benefits.

| Plan | US price | Billing |
| --- | --- | --- |
| Free | $0 | No subscription; planned limited sponsorship |
| Plus monthly | $4.99 | Monthly renewal |
| Plus annual | $49.99 | Annual renewal |
| Seasonal annual offer | $39.99 | First year, then standard annual renewal price ($49.99 at current plan), unless canceled |

Twelve monthly payments total $59.88. Standard annual saves $9.89 (16.5%); seasonal annual saves $10 (20.0%) vs standard annual, or $19.89 (33.2%) vs 12 monthly payments. Do not label $3.33/month as monthly billing: the full discounted annual amount is billed up front.

## Proposed annual calendar (US)

| Campaign | Suggested window | 2027 example, inclusive dates |
| --- | --- | --- |
| New Year's | January 1–7 | Jan 1–7 |
| Independence Day | July 1–7 | Jul 1–7 |
| Black Friday / Cyber Monday | Friday after Thanksgiving through following Monday | Nov 26–29 |

Use actual App Store offer availability and storefront timing, not device date alone. Do not announce a campaign before a tested release and configured offer. No campaign automatically scheduled by this document; 2027 dates illustrative, not launch commitments.

## StoreKit implementation (after baseline validation)

Use one subscription group, same-level monthly and annual products. Keep annual base price at $49.99; do not repeatedly change regular price. For launch, schedule a one-year pay-up-front introductory offer on annual product for eligible customers; Apple allows one introductory redemption per subscription group and one current plus one future offer per storefront. Schedule campaigns sequentially. For returning subscribers or monthly-to-annual conversion, consider separately configured offer codes with explicit eligibility and renewal terms, after sandbox verification. Do not promise discounts to already-active annual subscribers, automatic refunds, stacking, or repeated annual discounts. Offer codes may serve new/existing/expired subscribers depending on configured eligibility. Signed promotional offers can serve current or former subscribers but add infrastructure; defer. No custom billing or signing keys in app.

Use localized StoreKit prices, eligibility and verified purchase offer details as authority. Display full first-year charge, billing interval, normal renewal price and auto-renewal/cancellation terms, plus terms/privacy links. Never show offer as redeemable if eligibility or availability is unknown; no misleading countdown, clinical or weight-loss claims. Free access and existing entitlements unchanged. Website remains pre-release pricing proposal, no checkout or active sale banner.

## Tests (pending)

- OFFR-01: eligible new user during configured sale sees accurate localized first-year and renewal terms; outside window no sale.
- OFFR-02: prior introductory redemption / ineligible / unresolved status does not show a guaranteed discounted purchase.
- OFFR-03: returning subscriber or monthly upgrade via separately configured eligible offer code; check actual billing timing, no duplicate purchase or stacking.
- OFFR-04: current annual subscriber retains verified access; no automatic discount/refund or loss of existing benefits.
- OFFR-05: purchase/cancel/pending/restore, expiration, storefront change, offline, price unavailable; no ads for Plus, no data loss, no hardcoded checkout price.
- OFFR-06: verify renewal at standard price after discounted term, accessible price/terms and VoiceOver, no false urgency. Test with local StoreKit configuration and sandbox, not real purchases.

Official references: https://developer.apple.com/help/app-store-connect/manage-subscriptions/set-up-introductory-offers-for-auto-renewable-subscriptions/ ; https://developer.apple.com/help/app-store-connect/manage-subscriptions/set-up-subscription-offer-codes/ ; https://developer.apple.com/app-store/subscriptions/ . Recheck at configuration. No membership or expense incurred.
