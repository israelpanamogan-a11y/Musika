# Musika — Technopreneurship Prototype Pack

This folder packages the working Musika prototype for a technopreneurship
course. The prototype itself is the full-stack web application in this
repository: Flutter web front end + FastAPI/PostgreSQL back end.

## What is the prototype?

Musika is a two-sided marketplace that connects Filipino musicians with venues,
event organisers and recruiters. The prototype demonstrates:

- musician profiles and discovery
- venue/client gig posting and applicant management
- musician applications
- recruiter invites and recruitment placements
- paid Bulk Talent Search
- phased monetization and an admin overview

It is a **functional prototype**, not a production business. Payments,
subscriptions and some revenue streams are simulated or manually verified.

## Course deliverables in this folder

| File | Use |
| --- | --- |
| `prototype-brief.md` | Problem, solution, users, value proposition, core flows and status |
| `demo-script.md` | 10-minute live demonstration with exact accounts and clicks |
| `business-model-canvas.md` | Nine-block Business Model Canvas for Musika |
| `validation-plan.md` | Customer discovery, pilot design, metrics and experiments |
| `financial-model.md` | Assumptions, revenue streams, 12-month projection and break-even |
| `pitch-outline.md` | 12-slide pitch structure with talking points |
| `figma-make-prompt.md` | Ready-to-paste Figma Make prompt for the clickable prototype |
| `figma-screen-map.md` | Frame-by-frame screen map and prototype connections |
| `figma-prototype.md` | Figma file link, frame index and prototype flows |

## Figma prototype

The clickable demos are separate Figma Make apps, matching the one-screen
reference:

- Musician app: https://www.figma.com/make/LJMPh39w5I0JpkPFPJD6sB
- Client / venue app: https://www.figma.com/make/fO41tqoWclWqrKj2zVmzWc
- Recruiter app: https://www.figma.com/make/puzPH7PYx2bscZNxUUFnl0
- Design file: https://www.figma.com/design/GPaabOHkMwDXeRqhVrvf6c
- Prototype guide frame: https://www.figma.com/design/GPaabOHkMwDXeRqhVrvf6c?node-id=24-125

The musician app opens on the dashboard and uses a working bottom nav for
Dashboard, Gigs, Search, Applications and Profile. Gig cards open a bottom sheet
with Apply now.

The client / venue app opens on the venue dashboard and uses
Dashboard, Gigs, Applicants, Search and Profile. Clients can post a gig, review
and accept applicants, and invite musicians.

The recruiter app opens on the recruiter workspace and uses
Dashboard, Placements, Bulk Search, Invitations and Profile. Recruiters create
recruitment placements, review shortlists and buy Bulk Talent Search packages.
Purchases stop at payment pending until an admin verifies the reference.

All three apps animate tab changes, chips and bottom sheets. Sources live in
`musika-app/index.html`, `musika-client-app/index.html` and
`musika-recruiter-app/index.html`.

The design file opens on a single 390 × 844 marketplace screen. The full
25-mobile-frame and two-desktop-frame build is preserved on the
`Full flow (archive)` page for the musician application flow, client gig posting
and applicant review, recruiter Bulk Talent Search and invitations, and admin
payment verification.

The Figma file is a design prototype. The live Flutter app remains the source of
truth for working behaviour and data.

## Running the prototype

From the repository root:

```powershell
# 1. Backend (separate terminal)
cd backend
.venv\Scripts\python.exe -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8001

# 2. Frontend web (separate terminal)
cd frontend
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8001/api/v1
```

The already-built demo usually runs at:

- Web: `http://127.0.0.1:3000`
- API: `http://127.0.0.1:8001`

Reset the demo data before a presentation:

```powershell
cd backend
.venv\Scripts\python.exe -m app.seed --force
```

## Demo accounts

All demo passwords are `password123`.

| Account | Role | Use for |
| --- | --- | --- |
| `sunset@bar.ph` | Client / venue | Posting gigs, receiving applications, confirming hires |
| `club@cebubeats.ph` | Client / venue | Free venue account, 2-postings-per-month demo |
| `luna@musika.ph` | Musician | Applying to gigs, accepting invites |
| `star@label.ph` | Recruiter | Invites, recruitment placements, Bulk Talent Search |
| `admin@musika.ph` | Admin | Payment verification and monetization overview |

## What is real vs simulated

| Real in the prototype | Simulated or manual |
| --- | --- |
| Accounts, roles and permissions | Payments and payouts |
| Profiles, photos and discovery | Membership activation/renewal |
| Gigs, applications and booking flow | Promotional purchases |
| Invites and recruitment placements | Subscription billing |
| Bulk-search packages, shortlists and invitations | Transaction commissions |
| PostgreSQL records and ownership checks | Email delivery (console/dev sender) |
| Admin verification workflow | Production hosting, security and compliance |

## Recommended presentation flow

1. Problem and target users — 1 minute
2. Client posts a gig, musician applies — 2 minutes
3. Recruiter uses Bulk Talent Search — 2 minutes
4. Admin verifies payment — 1 minute
5. Revenue model and phased rollout — 2 minutes
6. Validation plan and next steps — 2 minutes

See `demo-script.md` for the exact clicks.
