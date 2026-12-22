# Musika — Gig-Matching System for Local Musicians

**An academic prototype.** Musika is a web-based system where musicians,
venues (clients), and recruiters connect around gigs. A client posts a gig,
musicians apply, the client accepts one applicant, and after the performance
both sides leave a review. Recruiters can also invite musicians directly.

| | |
| --- | --- |
| **Project title** | Musika: Gig-Matching System for Local Musicians |
| **Course** | *[Course code and title — fill in]* |
| **School** | *[School / department — fill in]* |
| **Adviser** | *[Adviser's name — fill in]* |
| **Author(s)** | *[Your name(s) — fill in]* |
| **School year** | *[e.g. 2026–2027]* |
| **Date** | November 10, 2026 |

> **Academic use notice.** This is a school project, not a service. All data is
> fictional seed data, no real personal information should be entered, and no
> real money is handled. See `docs/academic-use-notice.md`.

---

## Scope

**In scope**

- User accounts with three roles, JWT login with refresh tokens, logout that
  revokes sessions, and single-use password reset
- Musician profiles: genres, bio, minimum rate in pesos, availability, demo link
- Profile photos for every role, uploaded from the interface and validated on
  the server (real image type, size limit, server-generated filename)
- A notification centre in the header bell: the things waiting on you, and
  your recent activity, each linking to the screen it came from
- Gigs: post, edit, cancel, complete, with filters
- Applications: apply, withdraw, accept, reject
- Invites: send, accept, decline
- Reviews: 1–5 rating and comment, only after a gig is completed
- Role-based dashboards
- A single design system shared by every screen, built to the supplied
  high-fidelity mockups (dark canvas, mint accent, pill actions)
- A public phased pricing page (Phase 1 free growth, Free Venue Account with 2
  postings/month, 30-day Founding Venue Pass, planned promotions, Phase 3
  venue-only 3% fee off by default, planned subscriptions, and Phase 5 payment
  gating — informational only; no money is processed)
- A dedicated admin workspace: overview and needs-attention counts, a unified
  payment queue for bulk search, recruitment fees and role memberships, user
  search and suspension, monetization controls and a read-only audit log
- Manual-verification memberships: Founding Venue Pass ₱299, Musician Pro ₱99,
  Venue Pro ₱999 and Recruiter Pro ₱799, each 30 days. Requests stay pending
  until an admin verifies the reference; there is no automatic renewal
- A recruiter **Bulk Talent Search** module: ₱499 / ₱699 / ₱999 one-time
  packages, advanced filters, shortlist limits, comparison, bulk invitations and
  CSV export. Purchases remain pending until an admin verifies the real payment
  reference; the prototype has no online payment gateway
- A separate **Recruitment Campaign** service (₱999 per campaign, not bulk
  search) and the existing placement workflow with ₱175 fee records, kept
  distinct from Bulk Talent Search
- Flutter web front end (mobile-friendly) and FastAPI + PostgreSQL back end
- Seed data, automated tests, and documentation

**Out of scope (limitations)**

- Real payments, commissions and automatic recurring subscriptions
- Public hosting, custom domain, real users
- Messaging, push or email notifications, audio or video upload
- Identity verification of musicians or venues
- Legal review for the Data Privacy Act (not needed because no real data is collected)
- Native Android/iOS apps

## Roles and what each can do

| Role | Who they represent | What they can do |
| --- | --- | --- |
| **Musician** | Solo artists, bands, session players | Edit their profile and photo, browse gigs, apply with a message and demo link, withdraw, accept or decline invites, review a client |
| **Client** | Bars, venues, event organizers | Post and manage gigs, view applicants, accept or reject, mark complete, review the musician |
| **Recruiter** | Labels, producers | Browse the musician directory, send invites, track responses, run recruitment placements and Bulk Talent Search. Standard gigs belong to client/venue accounts. |
| **Admin** | Platform operator | Verify or reject manual payments, manage users and suspensions, change monetization, review recruitment fees and read the audit log. Cannot act as another role or edit user content. |

Every one of those functions is exercised end to end by
`backend/scripts/role_matrix.py` (47 steps), covered by the widget tests in
`frontend/test/role_functions_test.dart`, and checked for click-through
reachability by `frontend/test/ui_gaps_test.dart` (including the narrow-screen
menu, where a link that exists on desktop was missing).

### Admin is narrow and audited

The **admin** is a seeded back-office account, not a public sign-up role. It
handles four jobs: payments, monetization, users and the audit trail.

It does **not** act as a musician, client or recruiter. It cannot post gigs,
apply, invite or edit someone else's content, and it never sees or sets a
password. Suspension requires a reason, an admin cannot suspend themselves or
the last active admin, and every money, suspension and configuration change
writes an append-only audit row.

All admin routes are guarded by `require_roles("admin")` on the server. The
full route list, payment-queue rules and safety rules are in
`docs/admin-operations.md`. To reset demo data, run
`python -m app.seed --force` in `backend/` — that stays a command-line task.

## The core loop

1. A **client** posts a gig (title, genre, location, date, budget in ₱).
2. A **musician** applies with a message and an optional demo link.
3. The **client** accepts one applicant → the gig becomes **booked** and every
   other pending application is **rejected**, in a single database transaction.
4. The client marks the gig **complete**.
5. Both sides leave a **review** (1–5 stars + comment); the musician's average
   rating updates.

A **recruiter** can also invite a musician directly, and the musician accepts
or declines.

---

## Prerequisites

- Python 3.12+ (`py -3.12` on Windows)
- PostgreSQL 16+ (local `postgres` user on `localhost:5432`)
- Flutter 3.x + Dart (https://docs.flutter.dev) — Chrome for `flutter run -d chrome`
- Git

## Fastest way to run it

**One double-clickable script** — it checks PostgreSQL, starts the API, waits
for it to be healthy, then opens the web app:

```powershell
run_all.cmd
```

Then open **http://127.0.0.1:3000** and log in with `luna@musika.ph` /
`password123`.

Prefer to run the two halves separately? Both are double-clickable too:

```powershell
run_backend.cmd     # API  -> http://127.0.0.1:8001/docs
run_frontend.cmd    # Web  -> http://127.0.0.1:3000  (opens Chrome)
```

If `flutter run` cannot reach `pub.dev` (no internet), use the prebuilt app
instead — it needs neither Flutter nor a network:

```powershell
run_frontend_offline.cmd   # Web -> http://127.0.0.1:3000  (prebuilt)
```

> **Ports:** Musika uses **8001** for the API and **3000** for the Flutter web
> dev server, because another project on this machine already owns port 8000.
> Change both if you prefer.

## Manual quickstart

### 1 — Backend: venv, deps, env
```powershell
cd backend
# Only create the environment if it is not there yet (see the warning below).
if not exist ".venv\Scripts\python.exe" { py -3.12 -m venv .venv }
.venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
# Edit .env if your Postgres password differs (default: postgres/postgres, db: musika_api)
```

> **Never re-create an existing `.venv`.** Running `python -m venv .venv` over
> one that already exists repoints it at a different Python but leaves the
> installed packages alone, so the compiled parts (`asyncpg`, `greenlet`,
> `pydantic-core`) stop matching the interpreter and the API fails with
> *"No module named 'asyncpg.protocol.protocol'"*. If that happens, repair it
> with
> `.venv\Scripts\python.exe -m pip install --force-reinstall --no-cache-dir -r requirements.txt`
> — or delete `.venv` and start over.

### 2 — Database: migrate + seed
```powershell
alembic upgrade head
python -m app.seed
# Seed: 8 musicians, 2 clients, 2 recruiters, 6 gigs, applications, invites, reviews, 3 recruitment placements
```
Reseed from scratch at any time: `python -m app.seed --force`

### 3 — Backend: run the API
```powershell
uvicorn app.main:app --reload --port 8001
```
- API docs: http://127.0.0.1:8001/docs
- Health: http://127.0.0.1:8001/health

Docker (Postgres 16, host port 5433) — optional:
```powershell
docker compose up --build
docker compose exec api alembic upgrade head
docker compose exec api python -m app.seed
```

### 4 — Frontend: deps + run in Chrome
```powershell
cd ..\frontend
flutter pub get
flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://127.0.0.1:8001/api/v1
```
Or just run `run_backend.cmd` and `run_frontend.cmd` from the project root.

### 5 — Try the loop (3 tabs / accounts)
1. Log in as `sunset@bar.ph` (client) → Post a gig.
2. Log in as `luna@musika.ph` (musician) → Find it → Apply.
3. Back as client → View applicants → Accept (the gig becomes **booked**).
4. Mark complete → both leave a review.
5. Log in as `star@label.ph` (recruiter) → Musicians → Invite → the musician accepts in Invites.

## Demo accounts (password for all: `password123`)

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
| `admin@musika.ph` | admin | Musika Admin |

Sign-up also works: **Sign up** picks musician/client/recruiter and logs you in.
The admin account is seeded only; it is not offered on the public sign-up form.
The admin lands on **Overview** at `/admin`, with Payments, Users, Recruitment,
Monetization and the Audit log in the sidebar. Phase 3 remains the only revenue
feature that can be switched on in this prototype.

---

## Testing

```powershell
# Backend (needs PostgreSQL; auto-creates and resets a musika_test database)
cd backend
.venv\Scripts\activate
pytest -q
# Expected: 104 passed
```

> The test suite always runs against the dedicated **`musika_test`** database —
> it drops and recreates the schema for every test, so it must never point at
> your development database. `DATABASE_URL` in your shell is ignored by the
> tests; set `TEST_DATABASE_URL` if you need them somewhere else.

# End-to-end acceptance (the API must be running and seeded)
python scripts/acceptance.py
# Expected: ACCEPTANCE: 21/21 passed
python scripts/acceptance_auth.py
# Expected: AUTH ACCEPTANCE: 9/9 passed
python scripts/feature_audit.py
# Expected: 37/37 checks passed

# Frontend widget tests
cd ..\frontend
flutter analyze
flutter test
# Expected: No issues found; 205 passed

# Optional: regenerate the visual baselines (home, inner pages, dashboards, auth)
flutter test tool/render_preview.dart tool/render_pages.dart tool/render_dashboard.dart tool/render_auth_pages.dart tool/render_profile.dart --update-goldens
```

Results and analysis are in `docs/test-report.md`. Manual test cases are in
`docs/manual-test-cases.md`.

### Previewing the production build locally

The app uses path URLs (`/gigs`, `/dashboard`) — `usePathUrlStrategy()` in
`frontend/lib/main.dart` makes the browser's pathname the route, so a link to
a screen opens that screen. A plain static server returns 404 on a browser
refresh of any route except `/`, so use the helper script, which rewrites
unknown paths to `index.html` the way a real host does:

```powershell
cd frontend
flutter build web --release --no-web-resources-cdn --dart-define=API_BASE_URL=http://127.0.0.1:8001/api/v1
cd ..
python scripts/serve_web.py     # http://127.0.0.1:3000, deep links work
```

### Running with no internet

`flutter run` starts with `flutter pub get`, which contacts `pub.dev`. With no
network it fails with `Failed host lookup: 'pub.dev'`, and nothing is wrong
with the project — the packages are already downloaded.

Use the build that is already in `frontend/build/web` and serve it. No network
is needed at any point:

```powershell
run_backend.cmd                 # API on 8001
python scripts\serve_web.py     # app on 3000
```

Then open **http://127.0.0.1:3000**. If you are changing code and want the
dev server instead, skip dependency resolution explicitly — and keep
`-d chrome`, otherwise Flutter picks the Windows desktop device and tries to
download the Windows engine:

```powershell
cd frontend
flutter run -d chrome --no-pub --web-port 3000 --dart-define=API_BASE_URL=http://127.0.0.1:8001/api/v1
```

## Project structure

| Folder | What lives here |
| --- | --- |
| `backend/app/routers/` | FastAPI routers in the style of `auth.py` — musicians, gigs, applications, invites, reviews, dashboard, photos |
| `backend/app/schemas/` | Pydantic request/response models; lists return `{items, total, limit, offset}` |
| `backend/app/models/` | SQLAlchemy models: users, musician_profiles, gigs, applications, invites, reviews, password_reset_tokens |
| `backend/app/core/uploads.py` | Profile-photo validation: magic-byte sniffing, size limit, server-generated filenames |
| `backend/alembic/` | Migrations `0001_initial` (native enums, trigram + genre indexes), `0002_auth_hardening`, `0003_profile_photos` |
| `backend/scripts/` | End-to-end acceptance scripts run against a live API |
| `backend/tests/` | Pytest suite, self-resetting `musika_test` database |
| `frontend/lib/core/` | Theme, Dio API client with 401 refresh, token storage, router, shared widgets |
| `frontend/lib/features/` | Screens: home, gigs, musicians, dashboard, profile, applications, invites, reviews, songs |
| `frontend/assets/fonts/` | Inter variable font (bundled — no CDN dependency) |
| `frontend/tool/` | Visual-regression renderer — see `docs/design-system.md` |
| `docs/` | `system-plan.md`, `diagrams.md`, `manual-test-cases.md`, `test-report.md`, `user-manual.md`, `design-system.md`, `academic-use-notice.md`, `lean-canvas.md`, `business-model.md`, `openapi.json` |
| `Technopreneurship/` | Course-ready prototype pack: brief, demo script, Business Model Canvas, validation plan, financial model, pitch outline and one-page summary |
| `docs/usability/` | The complete usability test kit: plan, task scripts, consent form, note sheet, SUS form, results templates |
| `docs/future-work/` | Deployment and launch work that is **not** part of this project |
| `old files/` | **Prototype v1 (archived)** - the original Flask prototype, kept as evidence of the first iteration |
| `scripts/` | Submission packaging, clean-setup verification, usability report, and a local SPA preview server |

## Technology stack

| Layer | Technology |
| --- | --- |
| Front end | Flutter (web), Riverpod for state, go_router for navigation, Dio for HTTP |
| Back end | Python 3.12, FastAPI, SQLAlchemy 2 (async), Pydantic |
| Database | PostgreSQL 16 with Alembic migrations |
| Security | bcrypt password hashing, JWT access and refresh tokens, per-user write rate limits |
| Testing | pytest, a scripted end-to-end acceptance check, Flutter widget tests |
| Tools | Git, Docker Compose (optional), OpenAPI docs at `/docs` |

## API map (all under `/api/v1`)

- `GET /musicians`, `GET /musicians/{id}`, `GET/PUT /profile/me`
- `GET /gigs`, `GET /gigs/{id}`, `POST /gigs`, `PUT /gigs/{id}`, `POST …/cancel`, `POST …/complete`
- `POST /gigs/{id}/applications`, `GET …/applications`, `GET /applications/mine`
- `POST /applications/{id}/accept|reject|withdraw`
- `POST /invites`, `GET /invites/mine`, `POST /invites/{id}/accept|decline`
- `POST /gigs/{id}/reviews`, `GET /dashboard`, plus `POST /auth/*` and `GET /health`
- `POST /profile/photo`, `DELETE /profile/photo` — upload or remove your own photo

Full specification: `docs/openapi.json`, or the live page at
http://127.0.0.1:8001/docs.

## Key business rules (enforced on the server, never only in the interface)

- Only the gig owner can edit a gig, view applicants, and accept.
- Only musicians can apply — and not to their own gigs or to gigs that are not open.
- Accepting locks the gig row, books the gig, and rejects the other pending
  applicants in one transaction, so a gig cannot be double-booked.
- Reviews are allowed only after completion, and only between participants.
- No self-invites and no duplicate pending invites.
- Logout revokes every refresh token for the account; password reset tokens are
  single-use and stored hashed.
- A profile photo must really be a JPEG, PNG or WebP image (checked by its
  bytes, not by the name the client sent), must be under 2 MB, and is stored
  under a server-generated name. The upload route always acts on the signed-in
  user, so one account can never change another's photo.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `password authentication failed for user "postgres"` | Put your local password in `backend/.env` `DATABASE_URL`. |
| `database "musika_api" does not exist` | Create it (`CREATE DATABASE musika_api;`) then `alembic upgrade head`. |
| `Could not connect to the API` in the browser | Backend not running, or open `http://127.0.0.1:8001/health` first. Check `--dart-define=API_BASE_URL`. |
| Flutter web shows white page | Run `flutter clean; flutter pub get`, then `flutter run -d chrome --web-port 3000`. |
| `Failed host lookup: 'pub.dev'` / `'storage.googleapis.com'` | No internet. The packages are already cached: serve the existing build (`python scripts\serve_web.py`) or use `flutter run -d chrome --no-pub`. |
| `Rate limited (429)` | Rate buckets reset per test via `conftest.py`. In normal use the write limits are generous (10–20 per hour per user). |
| Tests fail to create `musika_test` | Ensure PostgreSQL is up; tests create the database as `postgres`. |
| Port 8000 busy / wrong app responds | **8000 belongs to another project.** Musika uses 8001 (API) and 3000 (web). |
| Password reset link points at the wrong place | Set `PUBLIC_WEB_URL` in `backend/.env` to your frontend URL (local: `http://127.0.0.1:3000`). The email is printed in the API terminal. |

## Limitations

These are deliberate scope decisions, not defects:

- **No payments.** Budgets and rates are peso values for realism only; no money
  moves through the system.
- **No public deployment.** The system runs locally. Deployment work that was
  prepared in advance is documented in `docs/future-work/`.
- **No real users.** All data is fictional seed data; see the academic use notice.
- **No messaging, and no push or email notifications.** The header bell shows
  what is waiting on you, derived from the dashboard's own activity (an invite,
  an application, a gig) rather than stored as notifications. "Mark all read"
  quiets the badge for the session.
- **No identity verification** of musicians or venues.
- **The rate limiter is in-process**, so it resets when the API restarts and is
  per-instance rather than shared.
- **Token refresh is stateless** except for the `token_version` counter, so
  individual access tokens stay valid until they expire (30 minutes) even after
  logout.
- **No native mobile app.** The web front end is mobile-friendly but not a
  packaged app.

## Future work

Not part of this project — see `docs/future-work/`:

Payment handling and commission · messaging · push and email notifications ·
audio demos ·
identity verification · public deployment with monitoring and a persistent rate
limiter · legal review for the Data Privacy Act · native mobile apps.

## Documentation

| Document | Purpose |
| --- | --- |
| `docs/diagrams.md` | Use-case, ERD, architecture, and the apply→accept→complete→review flowchart (with PNG exports in `docs/diagrams/`) |
| `docs/user-manual.md` | Step-by-step guide for each role, with screen references |
| `docs/manual-test-cases.md` | 37 manual test cases with expected/actual results, plus the usability-test results table |
| `docs/test-report.md` | Automated test results, requirements coverage, and known limitations of the test suite |
| `docs/usability/` | The complete usability test kit — plan, task scripts, consent form, note sheet, SUS form, results templates, and the script that tabulates the results |
| `docs/design-system.md` | Front-end design tokens, typography, and page anatomy |
| `docs/academic-use-notice.md` | Statement that all data is fictional and no real personal data should be entered |
| `docs/lean-canvas.md` | Background business concept (hypothetical — not implemented) |
| `docs/business-model.md` | Business model & pricing (hypothetical — not implemented) |
| `docs/system-plan.md` | The whole system plan: scope, roles, architecture, tests, and revenue model |
| `Technopreneurship/` | Course-ready prototype pack: brief, demo script, Business Model Canvas, validation plan, financial model, pitch outline and one-page summary |
| `docs/future-work/deploy.md` | Deployment and launch work that is out of scope |
| `docs/openapi.json` | Generated OpenAPI specification |

## Packaging the submission

```powershell
python scripts/package_submission.py           # build dist/musika-submission.zip
python scripts/package_submission.py --check   # verify contents without writing
```

The script includes only source, and refuses to package anything that should
not travel: virtual environments, `__pycache__`, `frontend/build`,
`frontend/.dart_tool` (which contains a full Chrome profile with cookies and
history), `.git`, and any `.env` file. It also scans the text files for
credential-shaped assignments and fails if it finds one, so
`backend/.env.example` is the only environment file in the submission.

## Clean-setup check

```powershell
python scripts/clean_setup_check.py
```

This is the "does it work on a clean machine?" test, and it is done against
the artefact that is actually submitted: it packages the project, unpacks it
into a scratch directory, creates an **empty database**, creates a **fresh
virtualenv**, installs the requirements from scratch, copies `.env.example` to
`.env`, runs the migrations, seeds, runs the whole test suite, starts the API
on a scratch port and runs both acceptance scripts, and finally builds the web
bundle. It then drops the scratch database and removes the directory.

Run it before the defense and before you submit.
