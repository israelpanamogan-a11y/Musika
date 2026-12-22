# Musika — User manual

A short guide for each role. Every account below is seeded demo data; the
password for all of them is `password123`.

> Screenshots of the designed screens live in `frontend/tool/preview/`.

---

## 1. Starting the system

Two windows:

```powershell
run_backend.cmd     # API on http://127.0.0.1:8001
run_frontend.cmd    # Web on http://127.0.0.1:3000 (opens Chrome)
```

Then open **http://127.0.0.1:3000** and log in.

---

## 2. Common: signing up and logging in

**Sign up** — click *Sign up* in the top right. Pick a role:

| Role | The screen then asks you to |
| --- | --- |
| Musician | Fill in your profile: genres, bio, rate, availability, demo link |
| Client / Venue | Post gigs and manage applicants |
| Recruiter / Label | Browse musicians and send invites |

You are logged in automatically after signing up.

**Log in** — click *Log in*. Enter your email and password.

**Log out** — click *Log out* in the top bar. This invalidates every active
session for the account, not just the current browser.

**Forgot your password** — on the login screen, click *Forgot your password?*,
enter your email, and a reset link is sent. In a local demo the link is
printed in the API terminal window (email delivery is not configured). The
link opens **/reset-password**, where you set a new password. Resetting a
password also signs out all other devices.

**The bell** - click the bell in the top bar to see what is waiting on you.
The badge counts the things that still need an answer: an invite to reply to,
an application waiting on a decision, a gig waiting for a musician. The panel
below it lists your recent activity as well - an invite, an application or a
gig, with how long ago it happened. Click any line to go straight to it, or
click **Mark all read** to quiet the badge until something new happens.

**Your profile** - every role has one. *My profile* in the top bar opens it.
Musicians fill in the full artist profile (genres, bio, rate, demo link,
availability); a venue or label gets the shorter form - name, location, about
text - plus the same photo uploader. The card on the right previews what other
people see.

---

## 3. Musician guide

Demo account: **luna@musika.ph** / `password123`

### 3.1 Complete your profile

*My profile* (top bar) → the form on the left, and a **preview** on the right
showing the card venues will see.

Fill in your name, location, genres (comma separated), bio, rate from (₱ / hr)
and demo link, then flip **Available for gigs** and press **Save profile**.

The preview updates as you type, so you can see whether your bio and genres
read well before you save.

Your profile is what venues see in the musician directory, so a photo-ready
name, genres, rate and a demo link matter more than a long bio.

### 3.2 Add a photo

At the top of *My profile* there is a round avatar next to an **Upload
photo** button.

- No photo yet? Click **Upload photo**, choose an image from your computer,
  and it uploads straight away. The button then says **Change photo**.
- Already have one? **Remove** clears it and puts your initials back.
- To see how it looks, open the musician directory — your photo is next to
  your name there and on your own profile page. It also replaces your
  initials in the top bar, next to your name.

**What is accepted:** JPEG, PNG or WebP, up to 2 MB. If the file is not really
an image, or it is too big, the screen says so and keeps your current photo.

### 3.3 Find and apply to a gig

1. Click **Find gigs** (or *Gigs* in the top bar).
2. Filter by search text, genre, location and sort order. **All open gigs**
   is a shortcut that really filters the board to gigs still accepting
   applications; click **All gigs** to show the full board again.
3. Click a gig to open it. You see the venue, date, location, budget and
   description.
4. Click **Apply now**, write a short message (why you, when you are
   available), check the demo link prefilled from your profile (change it only
   if this gig needs a different sample) → **Apply now**.

Your application appears as **pending** under *My applications*.

### 3.4 Manage your applications

*My applications* lists every gig you applied for.

- **The filter pills** at the top narrow the list: **All**, **Pending**,
  **Accepted**, **Rejected** or **Completed**. Each shows how many are in that
  state. A gig you were booked on moves to **Completed** once the venue marks
  it done.
- **Each row** shows the gig, the message you wrote with your application,
  and its current status.
- **Withdraw** appears while an application is still pending. If you withdraw
  and change your mind, you can apply again — the same application is
  re-opened with your new message rather than a second one being created.
- After the venue has decided, the row offers **View gig**. Once the gig is
  completed it also offers **Review**, which opens the review form directly.

| Status | Meaning |
| --- | --- |
| Pending | Waiting for the client to decide |
| Accepted | You are booked |
| Rejected | The client chose another applicant |
| Withdrawn | You withdrew it yourself |

*Withdraw* is available while an application is still pending.

### 3.5 Respond to an invite

*Invites* (top bar) lists the invites sent to you.

- **The filter pills** narrow the list: **Waiting**, **Accepted** or
  **Declined**, each showing how many.
- **Each invite** shows who sent it, their message, and its status. An invite
  that is still waiting is outlined in the accent colour.
- **Accept** and **Decline** are on the invite until you answer. After that
  the decision is final, so the invite only shows its status.

A recruiter sees the same screen with the invites they sent.

*Invites* lists invites sent to you. **Accept** or **Decline**. Only one
invite per recruiter can be pending at a time.

### 3.6 Review a client

After a gig is completed, open it and click **Leave a review**. Give 1–5 stars
and an optional comment. Your rating of the client is saved alongside the
client's rating of you.

### 3.7 Your dashboard

*Dashboard* is your workspace. It has four parts:

- **Your profile** — your photo, your name, whether you are available for
  gigs, and a **profile strength** bar. The bar counts five things: a photo,
  a bio, a demo link, your genres and your rate. It tells you what is still
  missing, so you know what to add next. **Upload photo** opens the file
  picker; **Edit profile** takes you to the profile form.
- **Needs your reply** — if something is waiting on you, it appears here: an
  invite to answer, an applicant to review, or a musician who has not replied
  to your invite. The button takes you straight to it.
- **At a glance** — the six numbers that matter for your role.
- **Recent activity** — your latest applications, invites and gigs, each with
  its status. **View all** opens the full list.

A client sees **Post a gig** in place of **Edit profile**. A recruiter does not
post standard gigs: the recruiter dashboard focuses on **Recruitment**,
**Placements** and **Bulk Talent Search**. Only client/venue accounts receive
gig applications. "Needs your reply" also works on a narrow screen: **My gigs**
is in the client account menu when the header collapses.

*Dashboard* shows pending / accepted / rejected applications, upcoming booked
gigs, waiting invites, and your average rating and review count.

### 3.8 Discover music

*Discover music* (top bar) is open to everyone — you do not need an account.

- **The genre pills** narrow the list: **All**, **Indie / Folk**, **Pop**,
  **Electronic** or **Punk / Soul**.
- **Each card** shows the artwork, a play button, the genre, the track title
  and the artist. Click a card to open that artist's profile.
- **Publish a song** in the page header takes you to sign up - publishing is
  open to any musician on Musika.

Audio hosting is a later phase, so the tracks currently use placeholder
artwork and titles with the real artist names behind them.

---

## 4. Client (venue) guide

Demo account: **sunset@bar.ph** / `password123`

### 4.1 Post a gig

**Post gig** in the top bar → fill in:

| Field | Notes |
| --- | --- |
| Title | What the gig is (e.g. "Friday Acoustic Set") |
| Genre needed | e.g. Acoustic, Band, DJ |
| Location | e.g. Makati |
| Date | The performance date |
| Budget | In pesos (₱). The live note under the field shows the proposed venue booking fee. |
| Description | Set length, equipment, what you need |

→ **Post gig**. The gig appears on the gig board immediately.

> The booking-fee note is informational only. The academic prototype does not
> process or store money.

### 4.2 Manage your gigs

**My gigs** (top bar) lists every gig you posted — the client's gigs and the
recruiter's too.

- **The filter pills** narrow the list: **All**, **Open**, **Booked** or
  **Completed**, each showing how many.
- **Each gig** shows the title, the genre and date, how many musicians have
  applied, and the budget.
- **Manage gig** opens it, where you can **View applicants** (and accept or
  reject them), **Mark completed**, **Cancel gig** and **Edit**.
- **Edit** only works while the gig is still open.

### 4.3 Manage a gig you posted

*Find gigs* → open one of yours. As the owner you also get:

- **Edit** (only while the gig is still open)
- **View applicants** — a list of everyone who applied
- **Accept** / **Reject** on each applicant
- **Mark completed** (once the gig is booked)
- **Cancel gig**

### 4.4 Accept an applicant

Click **Accept** next to one applicant. In a single database transaction the
gig becomes **booked** and every other pending application is automatically
**rejected**. The accepted musician sees the change on *My applications*
straight away.

You can only accept on a gig you posted, and only while the gig is open.

### 4.5 Complete and review

Click **Mark completed** after the performance. Both sides can then leave a
review. Your review updates the musician's average rating, which is shown on
their profile in the directory.

The **Leave a review** button only appears for the two people involved — you
and the musician you booked — and only once the gig is completed. Anyone
else visiting the gig is never offered it.

### 4.6 Dashboard

*Dashboard* shows your open / booked / completed / cancelled gig counts and
how many applicants are waiting for your decision.

The **Your photo** card at the top of the dashboard is where you upload your
own photo (JPEG, PNG or WebP, up to 2 MB) — musicians see it next to your
name when they apply to your gig. Click **Upload photo**, pick a file, and it
uploads straight away. **Remove** clears it.

### 4.7 Pricing (informational)

Open **Pricing** in the header or footer. The Year-1 model is:

- **Musicians are free** and keep 100% of the agreed gig fee.
- **Phase 1 — Initial growth (active):** free access for musicians and venues.
  **No booking fee** is charged in this phase.
- **Free Venue Account — ₱0.** Register, create a venue profile and post up to
  **2 standard gigs per calendar month**. The allowance resets automatically.
  Free accounts can receive applications and manage booking inquiries.
- **Founding Venue Pass — ₱299 per 30 days.** Optional. Gives **unlimited**
  standard postings, listing management and membership features. Renew after
  30 days. Activation and renewal are simulated; no payment is processed. An
  expired pass returns to the free tier.
- **Phase 2 — Promotions (planned):** 7-Day Gig Boost ₱199, 30-Day Gig Boost
  ₱499, Genre Spotlight ₱299. Optional and separate from posting. Not active in
  this prototype.
- **Phase 3 — Venue booking fee (implemented, off by default):** **3% of the
  agreed gig budget**, paid by the venue only and added on top. Charged only on
  a successfully confirmed booking. Musicians receive 100%. A confirmed booking
  keeps its fee. There is no minimum/maximum clamp and no membership-tier
  discount.
- **Phase 4 — Memberships (manual verification):** Musician Pro ₱99, Venue Pro
  ₱999, Recruiter Pro ₱799, each for 30 days. Request from the pricing page with
  a GCash / bank reference; the plan activates after an admin verifies it.
  Automatic renewal is not implemented.
- **Phase 5 — Integrated payments (locked):** requires **50+ successful
  bookings per month** and a verified payment integration. Not active; no
  transaction is shown as paid or successful.

The venue dashboard shows the **tier** (Free Venue Account or Founding Venue
Pass), the monthly posting usage for free accounts, expiry dates and the
activation/renewal button. When a free account reaches 2 postings, posting is
blocked until the allowance resets or the pass is activated. The **booking fee
calculator** on the Pricing page shows the current phase, lets you preview the
Phase 3 3% rate, and shows the fee, the total the venue pays and what the
musician receives. The post-a-gig budget field, applicant card and gig detail
page also show the applicable rate or "not active" state.

> Every price and phase is proposed. The academic prototype does not process or
> store money.

### 4.8 Admin workspace

Demo admin: **admin@musika.ph** / `password123`

Admin sign-in lands on **Overview** at `/admin`. The sidebar has Overview,
Payments, Users, Recruitment, Monetization and Audit log. On mobile the same
items are behind a bottom bar and **More** sheet.

**Overview** shows what needs attention: pending payments, placement disputes,
suspended users and gigs with no applicants after seven days. It also shows
growth, verified and pending revenue, recent admin activity, and the daily
checklist.

**Payments** is one queue for Bulk Talent Search purchases, ₱175 recruitment
fees and 30-day memberships (Founding Venue Pass ₱299, Musician Pro ₱99, Venue
Pro ₱999, Recruiter Pro ₱799). Open a row to see the payer, item, amount,
submitted reference and waiting time. Enter the real reference and **Verify and
activate**, or **Reject** with a required reason. Double verification returns a
conflict; nothing is activated without a reference, and the prototype never
shows a fake paid state. Membership requests are submitted from the pricing page
or the venue dashboard and stay pending until verified.

**Users** searches by name/email and filters by role or suspended status. Open
an account to see its summary and recent activity. **Suspend** requires a reason,
revokes every session and blocks login; **Reinstate** restores access. **Force
logout** revokes the refresh token. An admin cannot suspend themselves or the
last active admin, and never sees a password.

**Audit log** is read-only: time, admin, action, target, summary and before/after
values. It can be exported as CSV. There are no edit or delete controls.

**Monetization** shows phase status, growth and revenue. Only **Phase 3** can be
switched on in this prototype; its booking fee is **3%**, off by default. Phase 2,
4 and 5 remain read-only because their checkout, billing and payment integrations
are not implemented.

**Recruitment** shows all ₱175 placements. Verify a successful placement, record
the real fee reference, flag a dispute, or correct a record. Every action is
written to the audit trail.

---

## 5. Recruiter guide

Demo account: **star@label.ph** / `password123`

### 5.1 Browse musicians

**Hire musicians** opens the directory. Filter by name or bio, genre,
location, maximum rate, and *Available now*.

### 5.2 Send an invite

Open a musician → write a short message (why now, what for) → **Send
invite**. The musician sees it under *Invites* and can accept or decline. You
cannot send a second invite to the same musician while one is pending, and you
cannot invite yourself.

### 5.3 Dashboard

*Dashboard* shows how many invites you have sent, and how many were accepted
or declined.

The **Your photo** card at the top of the dashboard is where you upload your
own photo (JPEG, PNG or WebP, up to 2 MB). Click **Upload photo**, pick a
file, and it uploads straight away. **Remove** clears it.

### 5.4 Bulk Talent Search

**Bulk search** is a one-time premium service, separate from a Recruitment
Campaign. Packages:

- **Basic** ₱499 — 30 shortlist profiles
- **Advanced** ₱699 — 60 shortlist profiles
- **Professional** ₱999 — 100 shortlist profiles

Choose a package → review the order summary → **Create order**. The prototype
has no online payment gateway, so the purchase shows **Pending payment** with a
reference. An administrator verifies the real payment before the search credit
activates. The frontend never marks a purchase as paid by itself.

After verification, open **Bulk search** → **Start search**. In the search
session you can:

- filter by instrument/role, genre, city, province, region, experience,
  availability and performance type
- view real musician profiles and select up to the package limit
- add selected musicians to the shortlist, remove them, and compare the
  finalists
- send structured recruitment invitations to the shortlist
- monitor invitation statuses (pending, accepted, declined, expired)
- download the shortlist as a CSV

The profile data comes from the actual database. The export never includes
private contact details.

### 5.5 Recruitment placements and the ₱175 success fee

Open **Recruitment** from the header or the recruiter dashboard card.

To create a placement:

1. Choose the hiring client and the musician.
2. Enter the project, role, location, date, musician compensation,
   requirements and message.
3. Choose who pays the fixed **₱175 Recruitment Success Fee** — the recruiter
   or the hiring client. It is never charged to the musician.
4. Confirm the placement request. The fee is displayed before creation.

The workflow is:

1. Recruiter creates the placement → **pending musician**
2. Musician accepts or declines in **Placements**
3. Hiring client confirms the selection in **Placements**
4. Recruiter marks the placement successful → **pending verification**
5. Administrator verifies it → **successful**, fee **pending**
6. Administrator records the real payment reference → fee **paid**

The recruiter dashboard shows requests, discovered musicians, shortlisted
musicians, successful and pending placements, total fees, pending fees and paid
fees. The admin **Recruitment** screen shows all placements, verifies successes,
records payment references, flags disputes and corrects records with an audit
trail.

The fee is recorded **once** per musician per recruitment opportunity. It is
separate from the venue's 3% booking fee, Bulk Talent Search packages,
Recruitment Campaigns and Recruiter Pro subscriptions.

---

## 6. Reference: all screens

| Screen | Route | What it is for |
| --- | --- | --- |
| Home | `/` | Hero, the find-your-people search panel with genre pills, featured talent, open gigs, music, sign-up call to action |
| Sign up | `/signup` | Create an account with a role |
| Log in | `/login` | Sign in |
| Forgot password | `/forgot-password` | Request a reset link |
| Reset password | `/reset-password?token=…` | Set a new password |
| Gig board | `/gigs` | Browse and filter gigs |
| Post a gig | `/gigs/new` | Create a gig |
| Gig detail | `/gigs/:id` | View a gig; apply, manage applicants, complete, review |
| Edit a gig | `/gigs/:id/edit` | Edit an open gig you own |
| Musician directory | `/musicians` | Browse and filter musicians |
| Musician profile | `/musicians/:id` | View a musician, their reviews, and send an invite |
| Discover music | `/songs` | Browse tracks from the community |
| Pricing | `/pricing` | Year-1 prices, fee calculator, and the academic notice |
| Dashboard | `/dashboard` | Role-specific counts, recent activity, and your photo |
| My applications | `/applications/mine` | Track and withdraw applications |
| Bulk Talent Search | `/bulk-search` | Recruiter packages, purchase history and previous searches |
| Bulk search session | `/bulk-search/sessions/:id` | Filters, results, shortlist, comparison, invitations and CSV export |
| Recruitment placements | `/recruitment` | Recruiter, musician and client placement workflow with the ₱175 fee |
| Admin overview | `/admin` | Needs attention, growth, recent admin activity |
| Admin payments | `/admin/payments` | Verify or reject bulk-search and recruitment payments |
| Admin users | `/admin/users` | Search accounts, suspend, reinstate, force logout |
| Admin audit | `/admin/audit` | Read-only action log with CSV export |
| Admin recruitment | `/admin/recruitment` | Verify placements, monitor fees, flag disputes and audit corrections |
| My profile | `/profile/me` | Edit your profile and upload your photo - artist fields for musicians, name / location / about for venues and labels |
| Invites | `/invites/mine` | Accept or decline invites |

---

## 7. Troubleshooting for users

| Problem | What to do |
| --- | --- |
| "Could not connect to the API" | The backend is not running — start `run_backend.cmd` and check http://127.0.0.1:8001/health |
| "You're going a bit fast" | The write rate limit was reached (10–20 writes per hour). Wait a little and try again. |
| "Session expired. Please log in again." | Your session was revoked — this happens after logging out or resetting your password in another browser. |
| The page is blank | Run `flutter clean` then `flutter pub get`, then restart `run_frontend.cmd` |
| No gigs or musicians visible | The database is empty — run `python -m app.seed --force` in `backend/` |
| "That file is not a valid JPEG, PNG or WebP image" | The file was renamed but is not really an image. Save it as a real PNG or JPEG and try again. |
| "Photo is too large" | The file is over 2 MB. Resize it, or crop it, and upload again. |
| The photo does not appear after uploading | It may still be loading. Refresh the page; if it is still missing, the upload failed — check the message on the screen. |
