# Musika — Complete System Plan

> **One document for the whole project:** what Musika is, what it does, how it
> is built, how it is tested, and how it is intended to earn money.
>
> **Academic notice.** Musika is a school project. The implemented system does
> **not** handle money in any form. The revenue section below is a proposed
> business model for a future launch — it is not implemented in the code.

---

## 1. Project overview

| | |
| --- | --- |
| **Project title** | Musika: Gig-Matching System for Local Musicians |
| **Tagline** | Good music. Great people. Find your mix. |
| **Type** | Web-based marketplace (academic prototype) |
| **Currency** | Philippine peso (₱) |
| **Users** | Musicians, venues/clients, recruiters |

Musika connects local Filipino musicians with the venues and recruiters who
hire them. A client posts a gig, musicians apply, the client accepts one
applicant, and after the performance both sides leave a review. Recruiters can
also invite musicians directly.

**Problem being solved**

Independent and local musicians earn inconsistently because they have limited
access to paid gigs, limited reach, and little visibility for their work.
Venues and recruiters, in turn, have no simple place to find and compare local
talent.

**Solution**

One web app to get **booked, recruited, and visible** — honest rates in ₱,
verified reviews, and no middleman.

---

## 2. Scope

### In scope (implemented)

- Three roles: musician, client (venue/organiser), recruiter (label/producer)
- Sign up, log in, log out, refresh tokens, single-use password reset
- Musician profiles: genres, bio, minimum rate in ₱, availability, demo link
- Profile photos for every role, validated on the server
- Gig board with filters
- Gig posting, editing, cancelling, completing
- Applications: apply, withdraw, accept, reject
- Invites: send, accept, decline
- Reviews: 1–5 stars + comment, only after a completed gig
- Role-based dashboards
- Notification centre in the header bell
- Shared design system across every screen
- Flutter web front end + FastAPI/PostgreSQL back end
- Seed data, automated tests, and documentation

### Out of scope (limitations)

- Real payments, commissions, or subscriptions
- Public hosting or a custom domain
- Messaging, push notifications, email notifications
- Audio or video upload
- Identity verification
- Native Android/iOS apps
- Data Privacy Act review (no real personal data is collected)

---

## 3. Roles and permissions

| Role | Who they represent | What they can do |
| --- | --- | --- |
| **Musician** | Solo artists, bands, session players | Edit profile and photo, browse gigs, apply with a message and demo link, withdraw, accept/decline invites, review a client |
| **Client** | Bars, venues, event organisers | Post and manage gigs, view applicants, accept/reject, mark complete, review the musician |
| **Recruiter** | Labels, producers | Browse the musician directory, send invites, track responses, run recruitment placements and Bulk Talent Search. Standard gigs belong to client/venue accounts. |

An **admin** role handles payments, monetization, users and audit records. It
does not act as a musician, client or recruiter and does not bypass marketplace
rules: only the gig owner accepts, only musicians apply, reviews only after
completion, and one account cannot touch another's photo. Admin actions that
hide, suspend or change money always require a reason and are written to the
audit log. See `docs/admin-operations.md`.

---

## 4. Core user flow

1. A **client** posts a gig (title, genre, location, date, budget in ₱).
2. A **musician** applies with a message and an optional demo link.
3. The **client** accepts one applicant → the gig becomes **booked** and every
   other pending application is **rejected**, in one database transaction.
4. The client marks the gig **complete**.
5. Both sides leave a **review** (1–5 stars + comment); the musician's average
   rating updates.
6. A **recruiter** can also invite a musician directly; the musician accepts or
   declines.

---

## 5. Feature list

| Area | Features |
| --- | --- |
| **Accounts** | Sign up (role choice), login, logout with token revocation, refresh-token rotation, forgot/reset password |
| **Gigs** | Board with filters, detail page, post, edit, cancel, complete, my gigs |
| **Applications** | Apply, withdraw, view my applications, accept, reject |
| **Invites** | Send from the musician directory, view mine, accept, decline |
| **Reviews** | 1–5 stars + comment after a completed gig, shown on profiles and gigs |
| **Profiles** | Musician genres, bio, rate, availability, talent-search fields, demo link; profile photo upload for all roles |
| **Bulk Talent Search** | One-time ₱499/₱699/₱999 recruiter packages; advanced filters, shortlist limits, comparison, bulk invitations and CSV export |
| **Recruitment Campaign** | Separate ₱999-per-campaign promotion service (not bulk search); the existing placement workflow keeps its own ₱175 success-fee records |
| **Admin** | Overview and needs-attention queue; unified bulk-search, recruitment and membership payment verification/rejection; user search, suspension, reinstatement and force logout; monetization controls; read-only audit log with CSV export |
| **Dashboards** | Role-specific summary of what needs attention |
| **Notifications** | Header bell with waiting items and recent activity |
| **Discovery** | Musician directory, song discovery page, homepage sections |
| **Pricing** | Public phased pricing page: free growth phase, Free Venue Account (2 postings/month), 30-day Founding Venue Pass, planned promotions, Phase 3 venue-only 3% fee (off by default), planned subscriptions, Phase 5 payment gating, and a phase-aware calculator (informational — no payments processed) |
| **Design** | Dark canvas, mint accent, pill actions, responsive layouts, reduced-motion support |

---

## 6. Technical architecture

| Layer | Technology |
| --- | --- |
| **Front end** | Flutter web (Dart), Riverpod, go_router, Dio |
| **Back end** | FastAPI (Python 3.12+), SQLAlchemy async, Pydantic |
| **Database** | PostgreSQL 16, Alembic migrations |
| **Auth** | JWT access + refresh tokens, revocable sessions, bcrypt password hashing |
| **Uploads** | Server-validated profile photos (magic-byte sniffing, size limit, generated filenames) |
| **Deployment prep** | Dockerfile, `start.sh` migrations-on-deploy, Render blueprint, production config guard |

**High-level flow**

```
Browser (Flutter web)
        │  HTTPS / JSON
        ▼
FastAPI REST API  ──►  PostgreSQL
        │
        └──►  Local/remote photo storage
```

**Main backend modules**

- `backend/app/routers/` — auth, musicians, gigs, applications, invites, reviews, dashboard, photos
- `backend/app/schemas/` — request/response models; lists return `{items, total, limit, offset}`
- `backend/app/models/` — users, musician_profiles, gigs, applications, invites, reviews, password_reset_tokens
- `backend/alembic/` — schema migrations

**Main frontend modules**

- `frontend/lib/core/` — theme, API client with 401 refresh, token storage, router, shared widgets
- `frontend/lib/features/` — home, gigs, musicians, dashboard, profile, applications, invites, reviews, songs
- `frontend/assets/fonts/` — bundled Inter font (no CDN dependency)

---

## 7. Data model (summary)

| Table | Purpose |
| --- | --- |
| `users` | Account, role, name, email, password hash, photo |
| `musician_profiles` | Genres, bio, minimum rate, availability, demo link, average rating |
| `gigs` | Title, genre, location, date, budget, status, owner |
| `applications` | Gig + musician, message, demo link, status |
| `invites` | Recruiter + musician, gig (optional), message, status |
| `reviews` | Gig + reviewer + reviewee, rating, comment |
| `password_reset_tokens` | Single-use reset tokens |

Key business rules are enforced in the database/API, not only in the UI:
one acceptance per gig, no duplicate applications, reviews only after
completion, and ownership checks on every write.

---

## 8. Security and quality

- JWT access tokens with refresh rotation and server-side revocation
- Passwords hashed with bcrypt
- Role and ownership checks on every protected route
- Password-reset tokens are single-use and expire
- Profile photos validated by real file type, size, and server-generated name
- Rate limiting on sensitive write endpoints
- Production config guard aborts on weak secrets or wildcard CORS

### Testing (current state)

| Suite | Result |
| --- | --- |
| Backend pytest | 104 passed |
| Frontend widget tests | 205 passed |
| API acceptance | 21/21 passed |
| Auth acceptance | 9/9 passed |
| Feature audit | 37/37 checks passed |
| Role matrix | 47 steps |
| Manual test cases | 37 documented |

---

## 9. Revenue model — Year 1

> **Proposed, not implemented.** The system handles no money. Every price is
> informational only. Live phase state comes from `GET /api/v1/monetization`;
> defaults live in `frontend/lib/core/config/pricing_config.dart` and the
> `monetization_config` database row.

**Principle:** Musicians are free. Venues pay only when they get value.

### 9.1 Phased timeline

| Phase | When | Monetization | Prototype status |
| --- | --- | --- | --- |
| **1. Initial growth** | Months 1–2 | Free access; optional ₱299 Founding Venue Pass. No transaction commission. | **Active** |
| **2. Optional promotions** | Months 3–5 | ₱199 / 7 days; ₱499 / 30 days; ₱299 genre spotlight. | Planned; not active |
| **3. Venue booking fee** | Month 6 onward | **3% venue-only fee** on confirmed bookings. | Implemented; off by default |
| **4. Subscriptions** | After repeat usage | Musician Pro, Venue Pro, Recruiter subscription. | Planned; not active |
| **5. Payments** | 50+ bookings/month | Payment processing and commissions. | Locked; no payment integration |

Each phase has its own activation status from `GET /api/v1/monetization`.
Phase 3 is the only revenue feature that can be activated in this prototype.

### 9.2 Free Venue Account — ₱0

- Register and create a venue profile without a pass
- Up to **2 standard gig postings per calendar month**
- Receive applications and manage booking inquiries
- No booking fee while Phase 1 is active
- The allowance resets automatically each month
- Existing gigs can still be edited and managed

### 9.3 Founding Venue Pass — ₱299 per 30 days

- Valid for 30 days from activation
- **Unlimited** standard gig postings
- Create and maintain the venue profile
- Edit, manage and monitor every listing
- Basic venue features plus membership-exclusive features
- Must be renewed after 30 days to keep the pass benefits
- Simulated activation/renewal; no payment is processed

### 9.4 Phase 2 promotions — planned

| Product | Price | Duration | Benefit |
| --- | ---: | ---: | --- |
| Boost 7 days | **₱199** | 7 days | Pins a gig for a week |
| Boost 30 days | **₱499** | 30 days | Pins for a month + genre highlight |
| Genre spotlight | **₱299** | 30 days | Features the gig in a genre row |

Optional and separate from posting. Checkout is not active until a verified
promotion payment flow exists.

### 9.5 Phase 3 venue booking fee — implemented, off by default

- **3%** of the agreed gig budget
- Paid by the **venue only**, added on top of the musician's fee
- Charged only when a booking is confirmed
- No charge for applications, inquiries or unsuccessful bookings
- Musicians keep 100% of the agreed fee
- Calculated by the server; no manual editing
- A confirmed booking keeps the fee it was booked under
- Applies to **client/venue postings**; recruiter accounts do not post standard
  gigs and are monetized through recruitment placements and Bulk Talent Search
- **No minimum/maximum clamp and no membership-tier discount**
- The earlier 6%/5% trial is retired and is not combined with this phase

Examples:

| Budget | 3% fee | Venue pays | Musician receives |
| ---: | ---: | ---: | ---: |
| ₱2,000 | ₱60 | ₱2,060 | ₱2,000 |
| ₱5,000 | ₱150 | ₱5,150 | ₱5,000 |
| ₱10,000 | ₱300 | ₱10,300 | ₱10,000 |

### 9.5.1 Recruitment success fee — ₱175 (separate service)

- Fixed **₱175 per successfully hired musician**
- Charged only after: recruiter selected the musician, musician accepted,
  hiring client confirmed, and an administrator verified the successful
  placement
- Fee payer is chosen before the process starts: **recruiter or hiring client**
- Musicians never pay it and receive 100% of their agreed compensation
- One fee per musician per recruitment opportunity; separate opportunities
  can generate separate fees
- Payment status remains **pending** until a real/manual payment reference is
  verified by an administrator
- This is **not** combined with the venue 3% booking fee, bulk-search package
  purchase, Recruitment Campaign promotion, or Recruiter Pro subscription

### 9.6 Phase 4 plans - planned

| Plan | Price | Billing | Renewal |
| --- | ---: | --- | --- |
| Musician Pro | **₱99/month** | Monthly | Renews until cancelled |
| Venue Pro | **₱999/month** | Monthly | Renews until cancelled |
| Recruiter Subscription | **₱799/month** | Monthly | Renews until cancelled |

Basic features stay available to free users. Not active until plans and billing
are implemented.

### 9.7 Phase 5 — payments and commissions, locked

- Requires **50+ successful bookings in a month**
- Requires a secure, verified payment integration
- Tracks payment status, references, fees, payouts, refunds and cancellations
- Commission structure is "to be defined before activation"
- **Not active**: no transaction is displayed as paid or successful

### 9.8 How the owner gets paid

- **Founding Venue Pass**, planned **boosts** and planned **subscriptions**
  would be paid directly to Musika.
- The **Phase 3 booking fee** is charged to the venue when a booking is
  confirmed and refunded if the gig is cancelled.
- Phase 5's commission structure is **to be defined**; it is not combined with
  the Phase 3 rate.
- The prototype itself never processes or stores money.

### 9.9 Main risks

- **Leakage:** venues and musicians can move to Messenger and skip the fee.
- **Payment processor fees** reduce the later in-app margin.
- **Refunds and cancellations** need clear handling.
- **Low booking volume** makes the success fee hard to collect.
- **Boost adoption** may be lower than expected.

### 9.10 Cost structure (hypothetical)

- Hosting: API + PostgreSQL + CDN
- Payment processor fees (later phase)
- Marketing and community promotion
- Support and operations
- Development time
- Stream/audio hosting if demo uploads grow

### 9.10 Key metrics to watch

- Venues onboarded
- Active musicians
- Gigs posted per month
- Applications per gig
- Gigs booked per month
- Average gig value
- Boosts sold
- Founding Venue Passes sold
- Booking fees charged
- Leakage rate
- Repeat hiring rate

> All figures are starting hypotheses for this academic prototype, not
> financial advice. The system handles no money.

---

## 10. Roadmap

| Phase | Focus | Status |
| --- | --- | --- |
| **1. Core prototype** | Accounts, gigs, applications, invites, reviews, dashboards | Done |
| **2. Design system** | Shared UI, responsive layouts, motion, accessibility | Done |
| **3. Hardening** | Auth refresh/revocation, photo validation, rate limits, tests | Done |
| **4. Documentation** | User manual, test report, diagrams, usability kit | Done |
| **5. Pilot** | Real venues/musicians, free usage, measure booked gigs | Future |
| **6. Monetisation** | Phased rollout: free growth, planned promotions, Phase 3 venue-only 3% fee (off by default), subscription plans, Phase 5 payment gating | Phase 1 active |
| **7. Subscriptions** | Musician Pro, Venue Pro, Recruiter subscription; monthly renewal; not active | Future |

---

## 11. Demo accounts

Password for all: `password123`

| Email | Role | Name |
| --- | --- | --- |
| `luna@musika.ph` | musician | Luna Acoustic |
| `kiko@musika.ph` | musician | DJ Kiko Beats |
| `marco@musika.ph` | musician | Marco Mendoza |
| `aria@musika.ph` | musician | Aria Santos |
| `sunset@bar.ph` | client | Sunset Bar |
| `club@cebubeats.ph` | client | Cebu Beats Club |
| `star@label.ph` | recruiter | Star Label PH |
| `opm@records.ph` | recruiter | OPM Records |

---

## 12. How to run

```powershell
run_all.cmd
```

Then open **http://127.0.0.1:3000** and log in with
`luna@musika.ph` / `password123`.

- API docs: http://127.0.0.1:8001/docs
- Health: http://127.0.0.1:8001/health

---

## 13. Related documents

| Document | Contents |
| --- | --- |
| `docs/business-model.md` | Revenue model and pricing in detail |
| `docs/lean-canvas.md` | Background business concept |
| `docs/design-system.md` | Design tokens, typography, motion |
| `docs/user-manual.md` | Step-by-step guide for each role |
| `docs/test-report.md` | Automated test results and coverage |
| `docs/manual-test-cases.md` | 37 manual test cases |
| `docs/diagrams.md` | Use-case, ERD, architecture, flowchart |
| `docs/future-work/deploy.md` | Deployment and launch preparation |
