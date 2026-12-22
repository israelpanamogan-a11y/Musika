# Business model & pricing — phased Year 1

> **Academic prototype.** The system does **not** process or store real money.
> No payment, commission, subscription, boost or booking fee is actually
> charged. Every price and phase below is proposed and informational only. See
> `docs/academic-use-notice.md`.

## The growth-first principle

**Musicians and venues grow the community first. Paid features switch on only
when their phase is ready.**

- Basic musician and venue access stays free.
- Phase 1 has **no transaction commission**.
- Promotions, booking fees, subscriptions and payments are separate phases.
- A later phase never switches on just because a date passed; its activation
  conditions must also be met.
- A confirmed booking can never be charged twice.

All prices are in Philippine pesos (₱). The live phase state comes from the API
(`GET /api/v1/monetization`); the app configuration lives in
`frontend/lib/core/config/pricing_config.dart` and the database singleton
`monetization_config`.

---

## The five phases

| Phase | Timeline | Monetization | Status in this prototype |
| --- | --- | --- | --- |
| **1. Initial growth** | Months 1–2 | Free access; optional **Founding Venue Pass**. No transaction commissions. | **Active** |
| **2. Optional promotions** | Months 3–5 | Paid Gig Boosts and Genre Spotlights. | Planned; checkout not active |
| **3. Venue booking fees** | Month 6 onward | **3% venue-only fee** on successful bookings. | Implemented; **off by default** |
| **4. Subscription expansion** | After repeat usage | Musician Pro, Venue Pro, Recruiter Pro memberships. | Manual verification available; recurring billing planned |
| **5. Integrated payments** | 50+ successful bookings/month | Payment processing and transaction commissions. | Locked; payment integration not configured |

The administrator can see each phase's status and condition in the
monetization dashboard. Phase 3 is the only revenue feature that can be
activated in this prototype.

---

## Phase 1 — Initial growth (Months 1–2)

Everything needed to participate is free:

- Musicians can register, build a profile, browse gigs, apply and receive
  invites.
- Venues can register, create a venue profile, post up to **2 standard gigs per
  calendar month**, receive applications and manage booking inquiries.
- The **Founding Venue Pass — ₱299 per 30 days** is optional. It gives unlimited
  standard postings, listing management and membership features. Activation and
  renewal are simulated; no payment is processed.
- **No booking fee is charged in Phase 1.**
- No mandatory subscription for musicians.

## Phase 2 — Optional promotional revenue (Months 3–5)

Prepared but **not active** in this prototype:

| Product | Proposed price | Duration | Benefit |
| --- | ---: | ---: | --- |
| **7-Day Gig Boost** | **₱199** | 7 days | Pinned gig placement |
| **30-Day Gig Boost** | **₱499** | 30 days | Pinned placement + genre highlight |
| **Genre Spotlight** | **₱299** | 30 days | Featured genre-row placement |

Rules:

- Promotions are optional and charged separately.
- Standard posting and basic access do not require a promotion.
- Price, duration and benefits must be visible before purchase.
- A promotion checkout must use a verified payment flow. The prototype does not
  mark a promotion as paid or active without one.

## Phase 3 — Venue booking fees (Month 6 onward)

When an administrator activates Phase 3:

- **3% of the agreed musician gig budget**
- Paid by the **venue only**
- Added **on top** of the musician's fee
- The musician receives **100%**
- Charged only when a booking is successfully **confirmed**
- No charge for applications, inquiries, rejected requests or unsuccessful
  bookings
- Calculated by the server; users cannot change the fee manually
- A confirmed booking keeps the fee it was booked under
- Applies to **client/venue postings**; recruiter accounts do not post standard
  gigs and are monetized through recruitment placements and Bulk Talent Search

There is **no minimum or maximum clamp** and **no membership-tier fee discount**
in this phase. The earlier 6%/5% trial is retired and is not combined with this
3% rate.

Example:

| Gig budget | 3% venue fee | Venue pays | Musician receives |
| ---: | ---: | ---: | ---: |
| ₱2,000 | ₱60 | ₱2,060 | ₱2,000 |
| ₱5,000 | ₱150 | ₱5,150 | ₱5,000 |
| ₱10,000 | ₱300 | ₱10,300 | ₱10,000 |

Phase 3 is **off by default** and is switched on only from the admin
monetization dashboard.

## Phase 4 — Subscription expansion (after repeat usage)

The prototype now accepts these memberships through **manual payment
verification**; automatic recurring billing is still planned:

| Plan | Price | Term | Activation |
| --- | ---: | --- | --- |
| **Musician Pro** | **₱99** | 30 days | Admin verifies the reference |
| **Venue Pro** | **₱999** | 30 days | Admin verifies the reference |
| **Recruiter Pro** | **₱799** | 30 days | Admin verifies the reference |

Basic features remain available to free users. Requests stay pending until the
admin confirms the GCash / bank reference. There is no auto-renewal, card
charge, payout or commission in this prototype.

## Phase 5 — Integrated payments and commissions

Activation requires **both**:

1. **50+ successful bookings in a month**
2. A secure, verified payment integration

The prototype does **not** have a payment processor. Therefore:

- No transaction is shown as paid or successful.
- No payout, refund or commission is recorded as real money.
- The admin dashboard shows the monthly booking count and whether the payment
  integration is ready.
- The commission structure is explicitly marked "to be defined before
  activation".

## Separate paid service — Bulk Talent Search

Bulk Talent Search is a **one-time recruiter purchase**, not a subscription and
not the same thing as a Recruitment Campaign.

| Package | Price | Shortlist limit |
| --- | ---: | ---: |
| Basic Bulk Search | **₱499** | 30 profiles |
| Advanced Bulk Search | **₱699** | 60 profiles |
| Professional Bulk Search | **₱999** | 100 profiles |

Each package includes advanced filters, profile saving, comparison, individual
bulk invitations and a downloadable shortlist. The limit is the maximum number
of profiles saved in one purchased search.

Payment rule: the purchase stays **pending** until an administrator verifies a
real payment reference. This prototype has no online gateway, so the frontend
must never mark a package as paid by itself.

### Recruitment Campaign is separate

- **Bulk Talent Search** = the recruiter searches, filters, shortlists and
  invites musicians directly (₱499–₱999 per search).
- **Recruitment Campaign** = a separate promoted recruitment announcement at
  **₱999 per campaign**. It is not activated by a bulk-search package.
- **Recruitment placement success fee** = the existing structured placement
  workflow with its own **₱175** fee records and admin verification.

### ₱175 recruitment success fee

- Fixed **₱175 per successfully hired musician**, regardless of compensation.
- Charged only after the recruiter selects the musician, the musician accepts,
  the hiring client confirms, and Musika verifies the successful placement.
- The responsible payer is chosen before the process begins: **recruiter or
  hiring client**. It is never both, and never the musician.
- One fee per musician per recruitment opportunity. Separate opportunities can
  generate separate fees. Duplicate placements for the same opportunity are
  blocked by a database constraint.
- Musicians receive 100% of their agreed compensation.
- The fee is recorded as **pending** until a real/manual payment reference is
  verified in the admin dashboard. Payment is not simulated.
- This fee is separate from the venue 3% booking fee, bulk-search packages,
  Recruitment Campaigns and Recruiter Pro subscriptions.

| Successful placements | Total success fee |
| ---: | ---: |
| 1 | ₱175 |
| 2 | ₱350 |
| 5 | ₱875 |
| 10 | ₱1,750 |
| 20 | ₱3,500 |

These services use separate records and reporting. A bulk-search purchase never
creates a campaign or placement fee, and a campaign/placement never consumes a
bulk-search package.

---

## Admin monitoring

The admin-only monetization dashboard shows:

- Current monetization phase and each phase's status
- Registered musicians and venues
- Active venues (active pass or a gig in the last 30 days)
- Successful bookings this month
- Promotion, booking-fee, subscription and commission revenue
- **Recruitment success-fee revenue and pending fees**
- All recruitment placements, successful verification and payment references
- Disputed placements and audited admin corrections
- The 50-booking Phase 5 target
- Payment-integration readiness
- Phase 3 activation and rate controls

## Why this fits the growth stage

- **Free access first** protects musician and venue acquisition.
- **Optional promotions** create revenue without blocking participation.
- **A single, transparent 3% venue fee** is simple to understand when it starts.
- **Subscriptions wait** until repeat usage proves demand.
- **Payments wait** for both volume and real infrastructure.

> All figures are starting hypotheses for a school project, not financial
> advice. The system handles no money.
