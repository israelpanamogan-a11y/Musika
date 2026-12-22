# Admin operations

The admin is the trust and operations owner of the marketplace. Admin accounts
cannot act as a musician, client or recruiter, and never see or set passwords.

## Navigation

Admin routes use a dedicated shell: a left sidebar on desktop and a bottom bar
with a **More** sheet on mobile.

| Route | Purpose |
| --- | --- |
| `/admin` | Overview: needs attention, growth, recent audit activity |
| `/admin/payments` | Unified payment queue, detail, verify and reject |
| `/admin/users` | User search and filters |
| `/admin/users/{id}` | Profile, activity summary, suspend, reinstate, force logout |
| `/admin/recruitment` | Existing recruitment-fee screen with disputes |
| `/admin/monetization` | Existing phase, rate and promotion controls |
| `/admin/audit` | Read-only audit log with CSV export |

Admin sign-in now lands on `/admin`, not monetization.

The top bar carries the global search, a live local clock and a sun/moon
button. The button cross-fades the whole admin frame between dark and light
and remembers the choice in local storage; the marketplace itself always stays
dark. Both palettes use the same mint accent, soft status pills and hairline
borders, and the admin honours the OS "reduce motion" setting by skipping the
cross-fade.

The Overview is the daily work surface: attention rows with counts, revenue
and growth cards with sparklines, a 30-day sign-up/booking chart, a local
routine checklist with a progress ring, and recent audit activity. The top
search bar routes name/email searches to Users and reference-like searches to
Payments. **Preview all clear** temporarily zeroes the attention counts so the
animated layout can be demonstrated without changing data.

## Payment queue

The queue combines:

- **Bulk Talent Search purchases** — Basic ₱499 / Advanced ₱699 / Professional ₱999.
- **Recruitment placement fees** — fixed ₱175.
- **Memberships** — Founding Venue Pass ₱299, Musician Pro ₱99, Venue Pro ₱999 and Recruiter Pro ₱799 (30 days each).

Each row shows the payer, item, amount, submitted reference, status and waiting
time. Pending rows older than 24 hours get a red waiting tag.

- **Verify** requires the real reference entered by the admin. Verification is
  idempotent: a second attempt returns `409`.
- **Reject** requires a reason. Bulk-search purchases are cancelled; recruitment
  fees and membership requests are marked rejected.
- A membership request stays pending until verification. Verification creates
  or extends the entitlement for 30 days; for the Founding Venue Pass it also
  updates the venue posting allowance.
- The prototype never marks a payment paid from the browser. There is no fake
  success state.

Membership requests are created from the pricing page (Musician Pro, Venue Pro,
Recruiter Pro) or the venue dashboard (Founding Venue Pass) with a manual GCash
reference. The old `/membership/venue/renew` endpoint remains for backwards
compatibility, but the product UI uses the verified request flow.

## Users and safety

- Search by name/email; filter by role or suspended status.
- Suspension requires a reason, revokes every refresh token and blocks login,
  refresh and existing access tokens.
- An admin cannot suspend themselves or the last active admin.
- Force logout bumps `token_version`; password reset requests the normal email
  flow and never exposes a password.
- Login and token refresh reject suspended accounts with `403 account_suspended`.

## Audit log

Every write action stages an `admin_audit_log` row in the same transaction:

- payment verified / rejected
- user suspended / reinstated / forced logout
- monetization updated
- recruitment placement verified / fee paid / disputed / corrected

Rows store an actor snapshot (name and email), action, target, summary and
before/after JSON. The API only exposes list; there is no edit or delete route.

## Booking-fee alignment

The documentation, pitch and financial model use **3%**. The older 5% trial was
retired in code as well:

- `PHASE_3_BOOKING_FEE_PERCENT = 3.00`
- default monetization config `3.00`
- migration `0009` updates the singleton row and column default
- pricing tests now expect 3%

## Data and endpoints

Migrations:

- `0009_admin_ops.py` — user suspension fields and `admin_audit_log`.
- `0010_membership_payments.py` — `membership_plans`, `user_memberships` and
  `membership_payments`, with venue pass, Musician Pro, Venue Pro and Recruiter
  Pro plans seeded.

Membership routes:

- `GET /api/v1/membership/plans`
- `GET /api/v1/membership/me`
- `POST /api/v1/membership/request`

New endpoints:

- `GET /api/v1/admin/overview`
- `GET /api/v1/admin/payments`
- `POST /api/v1/admin/payments/{source}/{reference_id}/verify`
- `POST /api/v1/admin/payments/{source}/{reference_id}/reject`
- `GET /api/v1/admin/users`
- `GET /api/v1/admin/users/{id}`
- `POST /api/v1/admin/users/{id}/suspend`
- `POST /api/v1/admin/users/{id}/reinstate`
- `POST /api/v1/admin/users/{id}/force-logout`
- `GET /api/v1/admin/audit`

All routes require the `admin` role on the server.

## Not implemented yet

- Reports and content moderation (reports table, report button on gigs,
  profiles and reviews, dismiss/hide/remove actions).
- Recruiter account approval/flagging.
- Automatic recurring billing for memberships; every renewal is a new manual
  payment request in this prototype.
- CSV export for payments and users (audit CSV is implemented).
