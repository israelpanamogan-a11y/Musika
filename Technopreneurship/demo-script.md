# Musika — 10-Minute Demo Script

## Before the demo

1. Reset the data:
   ```powershell
   cd backend
   .venv\Scripts\python.exe -m app.seed --force
   ```
2. Confirm the API and web app are running:
   - `http://127.0.0.1:8001/health`
   - `http://127.0.0.1:3000`
3. Have these accounts ready:

| Account | Role |
| --- | --- |
| `sunset@bar.ph` / `password123` | Client / venue |
| `luna@musika.ph` / `password123` | Musician |
| `star@label.ph` / `password123` | Recruiter |
| `admin@musika.ph` / `password123` | Admin |

---

## Minute 0–1 — Frame the problem

**Say:**

> “Musicians find gigs through scattered Facebook groups and Messenger chats.
> Venues struggle to compare applicants. Recruiters copy-paste the same
> outreach. Musika puts profiles, gigs, applications, shortlists and
> recruitment into one workflow.”

Open the home page. Point out:
- clear value proposition for musicians and venues
- musician directory
- gig board
- pricing page

---

## Minute 1–3 — Venue posts a gig

**Log in as `sunset@bar.ph`.**

1. Open **Dashboard**.
2. Point out the **Founding Venue Pass** card and the posting usage.
3. Click **Post a gig**.
4. Fill in:
   - Title: `Friday Night Acoustic Set`
   - Genre: `Acoustic`
   - Location: `Makati`
   - Budget: `5000`
5. Point out the fee note: **no booking fee in Phase 1**.
6. Submit.

**Say:**

> “The venue owns standard gigs. Recruiters use a separate placement and
> bulk-search workflow, so the roles stay clear.”

---

## Minute 3–4 — Musician applies

**Log in as `luna@musika.ph`.**

1. Open **Find gigs**.
2. Open the new gig.
3. Click **Apply now**.
4. Add a short message and submit.

**Say:**

> “The musician applies with a message and demo link. The venue sees a
> structured applicant list instead of scattered messages.”

---

## Minute 4–5 — Venue accepts and books

**Log back in as `sunset@bar.ph`.**

1. Open the gig.
2. Show the applicant card.
3. Click **Accept**.
4. Show:
   - status becomes **booked**
   - payment breakdown: musician fee, fee state, venue total, musician receives

**Say:**

> “The musician receives 100% of the agreed fee. Any platform fee is paid by
> the venue, on top.”

Optional: if Phase 3 is enabled by admin, show the 3% venue booking fee and the
admin revenue card.

---

## Minute 5–7 — Recruiter uses Bulk Talent Search

**Log in as `star@label.ph`.**

1. Open **Bulk search**.
2. Show the three one-time packages:
   - Basic ₱499 — 30 profiles
   - Advanced ₱699 — 60 profiles
   - Professional ₱999 — 100 profiles
3. Click **Purchase Package** on Basic.
4. Show the order summary and create the order.
5. Point out the **pending payment** state and reference:
   - the prototype has no online gateway
   - the package does not activate from the frontend

**Switch to `admin@musika.ph`.**

6. Open **Monetization**.
7. In **Bulk search payments awaiting verification**, click **Verify**.
8. Enter a reference such as `GCASH-DEMO-001`.

**Switch back to `star@label.ph`.**

9. Click **Refresh** → **Start search**.
10. Show:
    - advanced filters
    - real musician results
    - selection counter
    - add to shortlist
    - compare
    - bulk invitations
    - CSV download

**Say:**

> “This is a separate paid service from a recruitment campaign. It gives the
> recruiter a structured way to discover and invite multiple musicians.”

---

## Minute 7–8 — Recruitment placement (optional)

If time allows:

1. As recruiter, open **Recruitment** → **New placement**.
2. Choose a hiring client and musician.
3. Point out the **₱175 success fee** shown before confirmation.
4. Show the status pipeline:
   - musician accepts
   - client confirms
   - recruiter marks successful
   - admin verifies
   - admin marks paid
5. Show the fee summary:
   - total fees
   - pending fees
   - paid fees

**Say:**

> “This is a separate revenue stream tied to a verified successful musician
> placement.”

---

## Minute 8–9 — Admin monetization overview

**Log in as `admin@musika.ph`.**

1. Open **Monetization**.
2. Show:
   - current phase
   - registered musicians and venues
   - active venues
   - monthly successful bookings
   - revenue cards
   - Phase 3 control
   - Phase 5 readiness target
   - pending bulk-search verification

**Say:**

> “Monetization is phased. Venue booking fees are off by default. Future
> phases stay locked until their conditions and integrations are ready.”

---

## Minute 9–10 — Close

**Say:**

> “Musika is a functional prototype, not a production payment platform.
> The next step is a city pilot with real venues and musicians, then a payment
> provider integration once booking volume is proven.”

Mention the validation plan:
- 15 customer interviews
- 5–10 pilot venues
- 30–50 musicians
- metrics: time to fill, applications per gig, repeat posting, paid-search
  conversion

Invite questions.
