# Musika — One-Page Course Summary

**Musika** is a Philippine music marketplace prototype that connects musicians
with venues, event organisers and recruiters.

## Problem
Musicians find paid gigs through scattered social media and chats. Venues
struggle to compare applicants. Recruiters repeat manual discovery and
invitation work.

## Solution
One workflow for:

- musician profiles and discovery
- venue gig posting and applicant management
- recruiter invites, placements and paid Bulk Talent Search
- reviews and completed-booking history

## Prototype
A working full-stack web app:

- Flutter web front end
- FastAPI + PostgreSQL back end
- musician, client, recruiter and admin roles
- real database records and permission checks
- automated tests

## Revenue model
- **Phase 1:** free access; optional ₱299 Founding Venue Pass for 30 days
- **Phase 2:** optional boosts and spotlights (planned)
- **Phase 3:** 3% venue booking fee, off by default
- **Phase 4:** subscriptions (planned)
- **Phase 5:** integrated payments only after 50+ monthly bookings
- **Separate:** Bulk Talent Search ₱499/₱699/₱999 one-time;
  recruitment placement fee ₱175

## What is real
Accounts, profiles, gigs, applications, booking flow, invites, placements,
bulk-search shortlists and invitations, and admin verification records.

## What is simulated
Payments, membership activation, subscriptions, promotions and commissions. No
real money is processed.

## Validation next step
Run an 8-week pilot with 5–10 venues, 30–50 musicians and 2–3 recruiters in one
city. Measure time to fill, applications per gig, repeat posting, shortlist
usage and paid-search conversion.

## Demo
- Web: `http://127.0.0.1:3000`
- API: `http://127.0.0.1:8001`
- Client: `sunset@bar.ph` / `password123`
- Musician: `luna@musika.ph` / `password123`
- Recruiter: `star@label.ph` / `password123`
- Admin: `admin@musika.ph` / `password123`

See `demo-script.md` for the 10-minute walkthrough.
