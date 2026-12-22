# Musika — Prototype Brief

## 1. One-line description

**Musika is a Philippine music marketplace that helps musicians get booked and
helps venues, organisers and recruiters find the right talent faster.**

## 2. Problem

### For musicians
- Paid gigs are fragmented across Facebook groups, Messenger chats and word of
  mouth.
- Musicians lack a professional profile that shows genres, rates, availability,
  portfolio and reviews.
- It is hard to prove reliability and build a repeat-hiring reputation.

### For venues and organisers
- Finding available, suitable musicians is slow and manual.
- Applications arrive through scattered messages with little structure.
- Comparing candidates and tracking booking decisions is difficult.

### For recruiters and labels
- Talent discovery is repetitive and does not scale.
- Shortlisting and inviting many musicians requires manual copy-paste work.
- There is no organised record of searches, invitations and placement fees.

## 3. Solution

A single platform with three connected experiences:

1. **Musician profile and discovery**
   - genres, instrument/role, experience, availability, rate, bio, demo link,
     photo and reviews
2. **Venue/client hiring**
   - post a gig, receive applications, compare applicants, accept, book and
     complete
3. **Recruiter tools**
   - direct invites, recruitment placements and paid Bulk Talent Search with
     advanced filters, shortlists, comparison, bulk invitations and CSV export

## 4. Target users

| Segment | Need |
| --- | --- |
| Independent musicians and bands | Consistent paid gigs and a credible profile |
| Bars, cafes, restaurants, wedding venues | Fast access to available local talent |
| Event organisers and corporate clients | Reliable booking and applicant comparison |
| Labels, producers and talent scouts | Scalable discovery, shortlisting and invitations |

## 5. Value proposition

### Musicians
> “Build one profile, get discovered, apply to real gigs and keep 100% of the
> agreed fee.”

### Venues
> “Post your event, receive structured applications and book a musician without
> chasing messages.”

### Recruiters
> “Search, filter, compare and invite multiple musicians in one paid workflow.”

## 6. Core prototype flows

### Flow A — Venue hires a musician
1. Client/venue posts a gig with budget, genre, location and date.
2. Musician applies with a message and demo link.
3. Venue reviews applicants and accepts one.
4. Gig becomes booked.
5. Venue marks it completed; both sides can review.

### Flow B — Recruiter discovers talent
1. Recruiter buys a Bulk Talent Search package.
2. Admin verifies the payment reference.
3. Recruiter filters real musician profiles.
4. Recruiter shortlists and compares candidates.
5. Recruiter sends individual invitations through the existing invite system.
6. Recruiter exports the shortlist as CSV.

### Flow C — Recruitment placement
1. Recruiter creates a placement for a hiring client and musician.
2. Musician accepts.
3. Client confirms the hire.
4. Recruiter marks the placement successful.
5. Admin verifies and records the ₱175 success fee.

## 7. Business model summary

- **Phase 1 — growth:** free access; optional ₱299 Founding Venue Pass for
  30 days.
- **Phase 2 — promotions:** optional boosts and spotlights (planned).
- **Phase 3 — venue booking fee:** 3% of a confirmed gig, paid by the venue,
  off by default.
- **Phase 4 — subscriptions:** Musician Pro, Venue Pro and Recruiter plans
  (planned).
- **Phase 5 — integrated payments:** locked until 50+ monthly bookings and a
  verified payment integration.
- **Separate services:** Bulk Talent Search (₱499/₱699/₱999 one-time) and
  Recruitment Campaign (₱999/campaign, distinct from bulk search).

## 8. Competitive advantage

- **Musician-first:** musicians never pay a commission in Year 1.
- **Local focus:** Philippine cities, venues, genres and peso pricing.
- **Structured hiring:** applicants, shortlists, comparisons and invitations in
  one place.
- **Two revenue engines:** venue/recruiter subscriptions and one-time
  recruiter purchases.
- **Transparent phased monetization:** no surprise fees during early growth.

## 9. Prototype status

The prototype is a working full-stack application:

- Flutter web front end
- FastAPI + PostgreSQL back end
- role-based access for musician, client, recruiter and admin
- real database records and ownership checks
- automated backend and frontend tests

### Not production-ready
- no real payment gateway or payout system
- no real email delivery
- local file storage for photos
- no production monitoring, legal compliance or scaling setup
- subscription and promotion purchase flows are not active

## 10. Success metrics for the course demo

- Time to fill a gig
- Applications per gig
- Applicant-to-booking conversion
- Repeat venue posting rate
- Recruiter shortlist-to-invitation rate
- Paid search conversion
- Placement success rate

## 11. Next step after the prototype

Run a pilot with 5–10 venues and 30–50 musicians in one city, validate the
booking and recruiter workflows, then connect a real payment provider such as
PayMongo before activating Phase 3 or Phase 5.
