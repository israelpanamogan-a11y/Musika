# Musika — Figma Make Prompt

Paste this into **Figma Make** after signing in. It describes the prototype to
generate. Do not copy CabadBuy's brand, colors, copy or layout — only use its
general marketplace interaction pattern as a reference.

---

## Prompt

Create a high-fidelity, clickable, mobile-first prototype for **Musika**, a
Philippine music gig marketplace that connects musicians with venues, event
organisers and recruiters.

### Product context

Musika has three main users:

1. **Musicians** — create a profile, browse gigs, apply, accept invites and get
   booked.
2. **Clients / venues** — post gigs, receive applications, review applicants and
   confirm bookings.
3. **Recruiters** — discover musicians, shortlist them and send recruitment
   invitations. They can buy a one-time Bulk Talent Search package.

There is also an **admin** view for monetization and payment verification.

### Design direction

- Mobile-first prototype: 390 × 844 frames.
- Dark music-industry aesthetic: near-black background, off-white text,
  restrained mint-green accent.
- Use Inter or a similar humanist sans-serif.
- Rounded 14–18 px cards, thin borders, generous spacing.
- One accent color only. Use it for primary actions, active chips and key
  numbers.
- Do not copy CabadBuy's green marketplace branding, logo, typography, card
  design, wording or screen composition.
- The reference is only for the general pattern: search-first home, filter
  chips, content cards, detail screen, bottom navigation and a checkout state.

### Navigation

Use a bottom navigation bar on mobile:

- Home
- Gigs
- Search
- Dashboard
- Profile

The Home screen should feel like a discovery feed, not a dashboard.

### Screens and content

#### 1. Home / Discover

- Small brand wordmark “musika”.
- Greeting: “Find your next gig.”
- Large search field: “Search gigs, musicians, venues…”
- Quick category chips: **Gigs**, **Musicians**, **Venues**, **Recruiters**.
- “Open gigs near you” horizontal cards:
  - Friday Night Acoustic Set — Sunset Bar — Makati — ₱5,000
  - Wedding Reception Band — Sunset Bar — Alabang — ₱15,000
  - Session Vocalist for Recording — Sunset Bar — Quezon City — ₱8,000
- “Featured musicians” horizontal cards:
  - Luna Acoustic — Vocalist — Acoustic / Pop — Manila — ₱3,000
  - DJ Kiko Beats — DJ — EDM / Hip-hop — Cebu — ₱4,500
  - Aria Santos — Vocalist — Pop / R&B — Cebu — ₱5,000
- A small “How Musika works” strip: Post → Apply → Book → Review.
- Bottom navigation.

#### 2. Gig board

- Search field.
- Filter chips: Genre, Location, Budget, Date.
- Gig cards with venue, title, location, budget, date and “Open” status.
- Empty state when filters return nothing.
- Tapping a gig opens Gig detail.

#### 3. Gig detail

- Back link.
- Gig title.
- Venue name, location and date.
- Budget: ₱5,000.
- Description.
- “Booking fee: not active in Phase 1” note.
- Primary **Apply now** button for musicians.
- For a venue owner, show **Applicants** and an **Accept** action instead.
- Application sheet:
  - message
  - demo link
  - Apply button
- Confirmation state: “Application sent.”

#### 4. Musician profile

- Photo/avatar, name, primary role, location.
- Genres.
- Experience and availability.
- Rate from ₱3,000.
- Bio.
- Portfolio/demo link.
- Reviews.
- **Invite** button for recruiters.
- **View gigs** or **Message** action.

#### 5. Client dashboard

- Greeting: “Hello, Sunset Bar.”
- Card: **Founding Venue Pass** — Active, unlimited postings,
  renew after 30 days.
- Stats: Open gigs, Applicants waiting, Booked gigs, Completed gigs.
- “Needs your reply” card: “2 applicants are waiting.”
- Recent activity list.
- Primary **Post a gig** button.

#### 6. Post a gig

- Title.
- Genre.
- Location.
- Date.
- Budget.
- Description.
- Fee note: “No booking fee in Phase 1.”
- **Post gig** button.
- Success state: “Gig posted.”

#### 7. Recruiter dashboard

- Greeting: “Hello, Star Label PH.”
- Cards: Bulk Talent Search, Recruitment placements, Invites.
- Primary **Open Bulk Search** button.
- Fee summary: Total fees, Pending fees, Paid fees.
- Recent activity.

#### 8. Bulk Talent Search home

- Title: **Bulk Talent Search**.
- Description: “Discover, filter, compare and invite multiple musicians in one
  paid search.”
- Credit banner: “You have 1 paid search credit.”
- Package cards:
  - **Basic** — ₱499 — 30 profiles
  - **Advanced** — ₱699 — 60 profiles
  - **Professional** — ₱999 — 100 profiles
- Each card has a **Purchase Package** button.
- Previous searches list.
- Pending payment list.

#### 9. Order summary and payment pending

- Order summary sheet:
  - package name
  - price
  - shortlist limit
  - one-time purchase note
  - Create order button
- Payment pending screen:
  - “Payment pending verification”
  - amount
  - reference, e.g. `BTS-DEMO123`
  - note: “No online gateway is connected. An admin verifies the real payment
    reference.”
  - no fake success state.

#### 10. Bulk search session

- Title: “Butuan vocalist search.”
- Package: Basic — 30 profiles.
- Filter panel:
  - Instrument / role
  - Genre
  - City
  - Province
  - Region
  - Experience
  - Availability
  - Performance type
- Search and Reset buttons.
- Results cards:
  - checkbox
  - photo
  - name
  - role
  - genres
  - experience
  - availability
  - short bio
  - View profile
- Selection counter: “3 / 30 selected.”
- Actions: Select All, Deselect All, Add Selected to Shortlist, Clear Selection.
- Shortlist section:
  - progress bar
  - cards with Remove and Compare
  - Compare button
  - Send Bulk Invitations
  - Download CSV
- Invitation form sheet:
  - Project name
  - Description
  - Role needed
  - Location
  - Performance date
  - Compensation
  - Requirements
  - Message
  - Send Invitations
- Invitation status list: Pending, Accepted, Declined, Expired.

#### 11. Admin monetization

Desktop or wide frame:

- Title: **Monetization overview**.
- Current phase card: Phase 1 — Initial growth.
- Growth stats: registered musicians, registered venues, active venues,
  successful bookings this month.
- Revenue cards: promotions, venue booking fees, subscriptions, commissions,
  Bulk Talent Search.
- Phase list with statuses: Active, Planned, Available, Locked.
- Phase 3 toggle and booking-fee rate.
- Pending Bulk Talent Search payments with a **Verify** action.

### Interactions and prototype connections

- Bottom navigation connects Home, Gigs, Search, Dashboard and Profile.
- Home search opens the gig board with the query filled.
- Category chips filter the home feed.
- Gig card opens Gig detail.
- Apply opens the application sheet; submit shows “Application sent.”
- Client dashboard “Post a gig” opens the form; submit shows “Gig posted.”
- Client opens a gig and sees applicant cards with Accept and Reject.
- Recruiter opens Bulk Search → Purchase Package → Order summary → Payment
  pending.
- Admin verifies payment → recruiter sees an active search credit.
- Recruiter starts a search → filters → selects musicians → adds to shortlist →
  compares → sends invitations → sees invitation statuses.
- Include hover, pressed and disabled states for primary actions.
- Include empty states for no gigs, no results, no shortlist and no invitations.

### Tone

Professional, local, music-focused and trustworthy. Short labels. Clear prices.
No fake “paid” state. The prototype must show that payments are pending manual
verification where relevant.

### What not to do

- Do not use CabadBuy's logo, name, colors, copy or product cards.
- Do not use food-delivery language.
- Do not show real payments as completed.
- Do not create fake musician profiles outside the provided demo content.

---

## Suggested generation order

1. Generate the mobile Home, Gigs, Gig detail and Musician profile.
2. Add the client dashboard and post-gig flow.
3. Add the recruiter Bulk Search flow.
4. Add the admin monetization frame.
5. Connect the interactions and review the prototype.
