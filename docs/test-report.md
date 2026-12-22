# Musika — Test report

This report records the automated verification performed on the system, plus
the manual evaluation results. It is the evidence behind the claims in Chapter
4 (Results) of the paper.

**Tested build:** commit `main`, 8 December 2026
**Environment:** Windows 11 · Python 3.12 · PostgreSQL 16 · Flutter 3.47
(Dart 3.13) · API on `http://127.0.0.1:8001` · database `musika_api`

---

## 1. Summary

| Suite | Command | Result |
| --- | --- | --- |
| Backend unit + integration | `pytest -q` | **104 passed**, 0 failed |
| Marketplace acceptance (end-to-end) | `python scripts/acceptance.py` | **21 / 21 passed** |
| Auth acceptance (end-to-end) | `python scripts/acceptance_auth.py` | **9 / 9 passed** |
| Feature audit (every endpoint the UI uses) | `python scripts/feature_audit.py` | **37 / 37 passed** |
| Role matrix (every function each role has) | `python scripts/role_matrix.py` | **47 / 47 passed** |
| Frontend widget tests | `flutter test test/widget_test.dart` | **8 passed**, 0 failed |
| Frontend responsive tests | `flutter test test/responsive_test.dart` | **45 passed**, 0 failed |
| Frontend access-control tests | `flutter test test/access_test.dart` | **32 passed**, 0 failed |
| Frontend photo-upload tests | `flutter test test/photo_test.dart` | **16 passed**, 0 failed |
| Frontend dashboard tests | `flutter test test/dashboard_test.dart` | **11 passed**, 0 failed |
| Frontend applications tests | `flutter test test/applications_test.dart` | **8 passed**, 0 failed |
| Frontend profile tests | `flutter test test/profile_test.dart` | **8 passed**, 0 failed |
| Frontend invites tests | `flutter test test/invites_test.dart` | **7 passed**, 0 failed |
| Frontend notification tests | `flutter test test/notifications_test.dart` | **8 passed**, 0 failed |
| Frontend songs and logo tests | `flutter test test/songs_test.dart` | **7 passed**, 0 failed |
| Frontend role-function tests | `flutter test test/role_functions_test.dart` | **13 passed**, 0 failed |
| Frontend reachability tests | `flutter test test/ui_gaps_test.dart` | **7 passed**, 0 failed |
| Frontend musician-card tests | `flutter test test/musician_card_test.dart` | **3 passed**, 0 failed |
| Frontend admin monetization tests | `flutter test test/admin_monetization_test.dart` | **2 passed**, 0 failed |
| Frontend admin operations tests | `flutter test test/admin_ops_test.dart` | **5 passed**, 0 failed |
| Frontend bulk search tests | `flutter test test/bulk_search_test.dart` | **2 passed**, 0 failed |
| Frontend recruitment-campaign tests | `flutter test test/recruitment_test.dart` | **3 passed**, 0 failed |
| Frontend motion tests | `flutter test test/motion_test.dart` | **2 passed**, 0 failed |
| Frontend motion-widget tests | `flutter test test/motion_widgets_test.dart` | **6 passed**, 0 failed |
| Frontend pricing tests | `flutter test test/pricing_test.dart` | **7 passed**, 0 failed |
| Frontend navigation-indicator tests | `flutter test test/nav_indicator_test.dart` | **5 passed**, 0 failed |
| Frontend static analysis | `flutter analyze` | **No issues found** |
| Clean-setup verification | `python scripts/clean_setup_check.py` | **24 / 24 steps passed** |
| Manual test cases | see `docs/manual-test-cases.md` | **37 / 37 passed** |

**Total automated checks: 437** (99 + 21 + 9 + 37 + 47 + 200 + 24), plus 37 manual cases.

---

## 2. Backend test suite

`pytest -q` - 104 passed. The suite creates and resets a dedicated
`musika_test` database for every test, so it never touches demo data.

| Test file | Tests | What it covers |
| --- | --- | --- |
| `test_auth.py` | 7 | Sign-up for each role, duplicate email, password length, unknown role, wrong password, login → me → refresh → logout flow, token type confusion |
| `test_auth_hardening.py` | 12 | Refresh-token version checking, logout revoking every session, idempotent logout, forgot-password not revealing account existence, reset-token single use, a new request invalidating the old token, reset revoking live sessions, short-password and unknown-token rejection, token stored hashed |
| `test_applications.py` | 6 | Apply, duplicate apply blocked, owner sees applicants, non-owner blocked, accept books the gig and rejects the others, withdraw, double-accept rejected, accept after cancel rejected |
| `test_gigs.py` | 6 | Public board and filters, detail and 404, create permissions, edit only by owner and only while open, cancel rejecting pending applications, complete only when booked |
| `test_musicians.py` | 6 | Directory listing and filters, detail, 404, musician-only profile endpoint, profile update permissions |
| `test_invites.py` | 3 | Invite creation, duplicate pending invite, self-invite, non-musician target, accept and decline, only the invited musician may respond |
| `test_reviews.py` | 2 | Reviews from both sides after completion, rating recalculated, review before completion blocked, unrelated user blocked, duplicate review blocked, rating range enforced |
| `test_dashboard.py` | 4 | Role-specific dashboard counts for musician, client and recruiter; recruiters see placement metrics and cannot post standard gigs; unauthenticated access blocked |
| `test_permissions.py` | 2 | Non-owner cannot reject an application; wrong musician cannot decline an invite |
| `test_rate_limits.py` | 4 | Write limits trip on post-gig and apply, the limit is per user rather than per IP, error envelope shape |
| `test_database_url.py` | 9 | Managed-Postgres URLs (`?sslmode=require`, `?channel_binding=…`) are translated for asyncpg, and local URLs are left untouched |
| `test_health.py` | 1 | `/health` reports the database as connected |
| `test_my_gigs.py` | 5 | "My gigs" returns only the caller's gigs, needs a signed-in user, leaves the public board public, and only the venue and the booked musician are offered a review once the gig is completed |
| `test_photos.py` | 15 | Profile photo upload and removal, the file being served back, the photo appearing on the profile, in the musician directory and on the venue's gigs, rejection of a non-image, of a mis-declared type, of an oversized file and of an empty file, a crafted filename not escaping the upload folder, replacing a photo deleting the old file, one user not affecting another, and all three roles being able to upload |
| `test_membership.py` | 2 | A new venue starts free with 2 monthly postings; the third is blocked; activating the pass unlocks unlimited posting; expiry reverts to the free allowance |
| `test_pricing.py` | 4 | Phase 1 has no fee, Phase 3 uses 3% with no old clamp, the fee is added on top, and a new gig exposes zero fee while Phase 1 is active |
| `test_monetization.py` | 4 | Public phase status starts in Phase 1; admin access is restricted; growth/revenue stats are reported; Phase 3 can be activated and its fee is snapshotted; Phase 2/4/5 cannot be activated prematurely |
| `test_recruitment.py` | 5 | The ₱175 success fee is created only after verified success, can be paid once, appears in recruiter/admin summaries, blocks duplicate opportunities, can be disputed/corrected with an audit trail, and is owner-protected |
| `test_bulk_search.py` | 2 | Purchase stays pending until admin verification; one purchase starts one session; filters, shortlist limits, duplicate prevention, bulk invitations, status sync, CSV export and ownership checks work |
| `test_admin_ops.py` | 5 | Overview and payment queue are admin-only; verify/reject activate or cancel a purchase, double-verify conflicts and audit rows are written; membership requests stay pending until admin verification then activate a plan; suspension blocks login and existing tokens, reinstate restores access; admins cannot suspend themselves and force-logout revokes the refresh token |

### What the suite is deliberately checking

The point of most of these tests is not that a feature returns 200 — it is
that a **rule is enforced on the server**. Each of these has at least one test
that calls the API directly and asserts the refusal:

| Rule | Test that proves it |
| --- | --- |
| Only the gig owner may accept | `test_accept_forbidden_for_non_owner` |
| A gig cannot be double-booked | `test_accept_double_accept_and_after_cancel` |
| Only musicians may apply | `test_apply_happy_and_rules` |
| No duplicate applications | `test_apply_happy_and_rules` |
| Reviews only after completion, by participants only | `test_review_rules` |
| No self-invites, no duplicate pending invites | `test_invite_happy_and_rules` |
| Logout revokes sessions | `test_logout_revokes_all_refresh_tokens` |
| Reset tokens are single-use and hashed | `test_reset_token_is_single_use`, `test_stored_reset_token_is_hashed` |
| Only a real image may be uploaded | `test_rejects_a_file_that_is_not_really_an_image` |
| The declared content type is not trusted | `test_rejects_a_declared_type_that_is_not_an_image` |
| An upload cannot exceed the size limit | `test_rejects_an_oversized_upload` |
| A client's filename cannot escape the upload folder | `test_a_crafted_filename_cannot_escape_the_upload_folder` |
| One account cannot change another account's photo | `test_one_user_cannot_see_or_change_another_users_photo` |

### The upload rules, and why they are written this way

An uploaded file is the one place where the client fully controls the input,
so the server checks the bytes rather than believing what the client says.

| Rule | How it is enforced |
| --- | --- |
| The file must really be a JPEG, PNG or WebP | The **magic bytes** are sniffed (`app/core/uploads.py`); the declared `Content-Type` is only a hint. A text file renamed to `.png` is rejected with 415. |
| The file must be under 2 MB | The limit is applied **while the bytes are read** (`read_limited`), so a client that lies about (or omits) `Content-Length` is still refused with 413. |
| The filename cannot be used to attack the filesystem | The stored name is a **server-generated UUID**; the client's filename is never used on disk. |
| A photo belongs to one account only | The route has **no user id in it** — it always acts on the signed-in user, so there is nothing to tamper with. |
| The upload folder cannot grow without bound | Replacing a photo **deletes the previous file**, and the tests use a temporary folder so they leave nothing behind. |

---

## 3. End-to-end acceptance scripts

These run against a **live** API and a seeded database, so they exercise the
whole stack over HTTP rather than calling functions.

### `scripts/acceptance.py` — 21 / 21 passed

Walks the complete marketplace loop and checks the guards around it:

health · login for three roles · public gig board · post a gig · apply ·
duplicate apply blocked · accept → gig booked · other applicants auto-rejected ·
complete → review from both sides → rating updated · invite sent · duplicate
invite blocked · invite accepted · non-owner cannot see applicants · musician
cannot post gigs · anonymous dashboard blocked · all three dashboards load ·
withdraw an application.

### `scripts/acceptance_auth.py` — 9 / 9 passed

login works · logout returns 200 · refresh token revoked after logout · access
token still valid until it expires · forgot-password returns 202 · unknown
email also returns 202 (no account enumeration) · reset token stored as a
64-character hash · invalid reset token rejected · short password rejected.

### Feature audit — 37 / 37 passed

`backend/scripts/feature_audit.py` calls **every endpoint the web UI calls**,
as each role, against the live database — and checks not just the status code
but that the data is right. It covers:

| Area | Checks |
| --- | --- |
| Public surfaces | Gig board, musician directory, search + filters on both |
| Musician | Profile read and update, my applications, invites received, dashboard |
| Client | Post a gig, gig detail, edit gig, dashboard |
| Recruiter | Dashboard, invites sent |
| Profile photos | Upload a photo, the photo showing on the profile, the photo showing in the musician directory, a client uploading a photo, that photo showing on their gigs, a text file being refused (415), and the photo being removed |
| The full loop | Apply → client sees applicants → accept → gig is `booked` → complete → both sides review → musician's average rating updates |
| Permission guards | Musician cannot post a gig (403) · client cannot apply (403) · non-owner cannot see applicants (403) · anonymous dashboard refused (401) · a settled application cannot be withdrawn (409) · a completed gig cannot be cancelled (409) |

This is the layer that answers "does every screen have real data behind it".

---

## 4. Frontend tests

`flutter test` - 205 passed (8 widget + 45 responsive + 32 access-control + 16
photo-upload + 11 dashboard + 8 applications + 8 profile + 7 invites + 8
notifications + 7 songs + 13 role functions + 7 reachability + 3 musician card
+ 2 motion + 6 motion widgets + 7 pricing + 5 navigation-indicator + 2 admin
monetization + 5 admin operations + 2 bulk search + 3 recruitment campaign).
`flutter analyze` - no issues found.

| Test | What it covers |
| --- | --- |
| `formatPeso uses ₱ everywhere` | Currency formatting never shows a bare number |
| `login renders fields and friendly error` | The form renders and a rejected login shows the server's message rather than a generic failure |
| `signup has role picker` | All three roles are selectable |
| `gig detail loads with fake API` | The gig detail screen renders from an API response and shows the apply form to a musician |
| `forgot password screen asks for an email and confirms` | The request is sent and the neutral confirmation is displayed |
| `reset password screen validates matching passwords` | Mismatched passwords are rejected client-side |
| `status chips render` | Status labels render in their expected states |
| `MusikaApp boots to home` | The application starts and the home route renders |

### Pricing tests — 7 passed

`flutter test test/pricing_test.dart` covers the phased model:

- Phase 1 has no booking fee: ₱5,000 → ₱0 and venue total ₱5,000.
- The Phase 3 preview uses 3% with no old min/max clamp: ₱2,000 → ₱60,
  ₱5,000 → ₱150, ₱10,000 → ₱300, ₱50,000 → ₱1,500.
- The fee is added on top: ₱5,000 → ₱5,150.
- The Pricing page shows the phased roadmap, both venue tiers, planned
  promotions/subscriptions and the academic notice.
- The calculator switches between the current 0% and Phase 3 3% preview and
  updates the fee, venue total and musician amount.
- The calculator rejects a budget above ₱1,000,000.
- The Pricing page lays out at phone width without overflow.

### Admin monetization tests — 2 passed

`flutter test test/admin_monetization_test.dart` covers the admin-only screen:

- Current phase, growth metrics, revenue cards and phase statuses render.
- The Phase 3 toggle and rate save send the expected admin update payloads.

### Admin operations tests — 5 passed

`flutter test test/admin_ops_test.dart` covers the new admin surface:

- Overview renders attention cards, growth tiles and audit activity.
- Payments renders the pending item, reference, amount and 24h waiting tag.
- Users renders the account list and active status.
- User detail renders suspend, force-logout and reset actions plus recent activity.
- Audit log renders the read-only entry and CSV export control.

### Bulk search tests — 2 passed

`flutter test test/bulk_search_test.dart` covers the recruiter workflow:

- The three package cards render, and the order flow ends in a clearly marked
  payment-pending state rather than a fake success.
- The session page renders the advanced filters, real musician results,
  shortlist capacity, selection counter and add-selected action.

### Recruitment campaign tests — 3 passed

`flutter test test/recruitment_test.dart` keeps the separate recruitment
campaign/placement flow covered: the recruiter sees the fee summary and fixed
₱175 fee, the new-placement dialog shows the fee before confirmation, and a
musician can accept a pending placement.

### Recruitment success-fee tests — 3 passed

`flutter test test/recruitment_test.dart` covers the ₱175 workflow:

- The recruiter sees the fee summary, fixed ₱175 per placement, placement card
  and pending status.
- The new-placement dialog displays the fee before confirmation.
- A musician can accept a pending placement through the placement action.

**Visual regression baselines.** The render tools in `frontend/tool/` draw
every designed screen to PNG baselines in `frontend/tool/preview/`:
`render_preview.dart` (home, header, footer, gig board, login, phone width),
`render_pages.dart` (gig detail in three states, post gig, review, musicians,
musician profile, songs, applications, invites), `render_dashboard.dart` (the
three dashboards and the notification panel), `render_auth_pages.dart` (the
auth flows) and `render_profile.dart` (musician and venue profiles). They are
kept outside `test/` so they do not run in the normal test pass, and are
regenerated with `flutter test tool/<name>.dart --update-goldens` after a
design change.

### Design review against the mockups

The whole interface was rebuilt on one design system and checked screen by
screen against the supplied mockup set (10 musician screens, 9 venue screens,
7 public screens). Every screen was rendered to PNG and compared side by side
with its reference; the renders in `frontend/tool/preview/` are the record.

| Mockup group | Implemented in | What was matched |
| --- | --- | --- |
| `public/01-home` | `features/home/` | "Find your / mix." hero with featured card and floating chips, one search panel with genre pills, talent wall, full-bleed mint gigs band, track wall, full-bleed join band |
| `public/02-07` auth | `features/auth/` | Split screen with mint glow and waveform, eyebrow + oversized headline, dark form card, pill submit, three role cards on sign-up, sent / done states |
| `musician/01`, `venue/01-02` | `features/dashboard/` | Profile headline, "needs you" cards, stat row, recent activity, role-specific wording |
| `musician/02` | `features/notifications/` | Dot rows, title with age, "Mark all read", bell badge |
| `musician/03-05`, `venue/06-07` | `features/gigs/` | Board head + filter row, gig cards with uppercase status chips, detail with applicant panel, owner actions, review card, apply panel |
| `musician/07-08` | `features/applications/`, `features/invites/` | Counted filter pills, list cards, withdraw / respond actions |
| `musician/09`, `venue/09` | `features/profile/` | Artist form with preview card; organiser form for venues and labels |
| `musician/10` | `features/reviews/` | Star picker, review card, submit action |
| `venue/03-05` | `features/gigs/` | My gigs, post and edit gig forms with section cards and salary field |
| `venue/08` | `features/musicians/musician_detail_screen.dart` | Back link, headline card with rate and stars, About, Reviews, glowing invite card |
| `musician/06` | `features/songs/` | Track wall with vinyl grooves and centred play, page-head publish action |

### Photo-upload tests — 16 passed

`frontend/test/photo_test.dart` covers the parts of the photo feature that
belong to the client: turning the server's path into a URL it can load,
showing initials when there is no photo, and the whole upload / reject /
cancel / remove flow on the profile screen.

| Test | What it covers |
| --- | --- |
| `resolvePhotoUrl` (5) | The API origin drops the versioned path, an absolute URL is left alone, a server-relative path is resolved against the API origin, the resolved URL points at the uploads folder and not the API path, and an empty value becomes null |
| `UserAvatar` (3) | Initials when there is no photo, the photo is used when there is one and points at the right URL, a single-letter name falls back to one letter |
| `PhotoRow` (4) | Upload offered when there is no photo, change and remove offered when there is one, controls disabled while busy, and the button actually firing |
| Profile flow (4) | A successful upload updates the preview, a rejected upload shows the server's message and leaves the preview alone, cancelling the file dialog changes nothing, and removing the photo clears the preview |

The file picker is behind a provider (`photoPickerProvider`), so the widget
tests swap in a fake instead of opening a real file dialog.

### Dashboard tests — 11 passed

`frontend/test/dashboard_test.dart` covers the dashboard for the three roles:
the greeting and the profile card, the profile-strength bar and the advice
under it, the six "at a glance" numbers, the "needs your reply" card and the
name it shows, and the recent-activity rows with their titles, types and
status pills.

| Test | What it covers |
| --- | --- |
| `greets the user and shows their profile card` | The greeting, the role/location/genres line, the strength label and percentage, and the availability line |
| `says what is missing from the profile` | The advice under the bar names the parts that are missing |
| `shows the stat cards for the role` | The six musician numbers, with their labels |
| `asks for a reply and names who is waiting` | The musician sees "1 invite is waiting", who sent it, and the button that takes them there |
| `a client is told an applicant is waiting` | The client sees the applicant count, who applied, which gig, and a "View applicants" button |
| `recent activity shows the title, the type and the status` | The activity rows show the title, the type and the status pill |
| `an activity row shows initials from the first two words` | "AUDIT loop gig" reads "AL", "Star Label PH" reads "SL" |
| `the profile card offers the photo and profile actions` | The upload and edit buttons |
| `a client is offered to post a gig instead of edit a profile` | The second button is role-appropriate |
| `an active pass shows unlimited posting and the Phase 1 fee state` | The Founding Venue Pass card shows Active, unlimited postings and no booking fee in the current phase |
| `a free venue shows the monthly posting usage and upgrade` | The Free Venue Account card shows 1 of 2 postings, the current no-fee state and the activation button |

### Applications tests — 8 passed

`frontend/test/applications_test.dart` covers the "My applications" screen:
the heading, the filter pills and their counts, the application rows, and the
two actions.

| Test | What it covers |
| --- | --- |
| `has the heading and the intro line` | The eyebrow, the title and the subtitle |
| `shows a filter pill for each status with its count` | All / Pending / Accepted / Rejected, each with its count |
| `lists every application with its message and status` | The gig title, the message the musician wrote, and the status |
| `shows initials from the first two words of the gig title` | "AUDIT loop gig" reads "AL", "Friday Night Acoustic Set" reads "FN" |
| `a pending application can be withdrawn` | The withdraw button posts to `/applications/{id}/withdraw` |
| `filtering by pending shows only the pending one` | The filter narrows the list |
| `the all filter shows everything again` | The filter can be cleared |
| `offers a way to find more gigs` | The "Browse gigs" button |

### Profile tests — 8 passed

`frontend/test/profile_test.dart` covers the profile screen: the heading, the
labels sitting above the fields, the live preview, and what gets saved.

| Test | What it covers |
| --- | --- |
| `has the heading and the intro line` | The eyebrow, the title and the subtitle |
| `labels sit above the fields, with help text` | Every label, and the help under Genres and Demo link |
| `the rate is grouped with thousands separators` | The rate shows as "3,000" |
| `shows a preview of the musician card` | The preview card and the note under it |
| `the preview follows what you type` | The preview updates as the fields change |
| `saving sends the rate as a plain number` | The grouped "3,000" is sent to the API as "3000" |
| `offers the photo controls and the availability switch` | The upload button, the hint and the switch |
| `turning the switch off marks the musician unavailable` | The switch changes the preview and what is saved |

### Invites and notification tests - 15 passed

`frontend/test/invites_test.dart` covers the Invites screen: the heading, the
filter pills and their counts, the invite card, the accept and decline
buttons, and what a recruiter sees instead.

`frontend/test/notifications_test.dart` covers the notification centre: the
list built from the dashboard, the relative times, the bell opening the panel,
and "Mark all read" clearing the badge.

| Test | What it covers |
| --- | --- |
| `has the heading and the intro line` | The eyebrow, the title and the subtitle |
| `shows a filter pill for each status with its count` | Waiting / Accepted / Declined, each with its count |
| `shows only the invites that are waiting` | The default filter shows the unanswered invites |
| `shows initials from the first two words` | "Star Label PH" reads "SL" |
| `a waiting invite can be accepted or declined` | The accept button posts to `/invites/{id}/accept` |
| `filtering by accepted shows the accepted invite` | The filter narrows the list |
| `a recruiter sees the invites they sent` | The different wording, and no accept button |
| `buildNotifications` (3) | Recent activity becomes notifications, with the right wording per status and the right link |
| `timeAgo` | "just now", "5m ago", "3h ago", "2d ago" |
| `shows a badge with how many things are waiting` | The badge counts the things needing an answer |
| `clicking it opens the notification panel` | The bell opens the panel and the list is in it |
| `mark all read clears the badge` | "Mark all read" quiets the bell for the session |
| `the panel says when there is nothing` | The empty message |

### Songs and logo tests — 7 passed

`frontend/test/songs_test.dart` covers the "Discover music" page and the new
logo mark.

| Test | What it covers |
| --- | --- |
| `has the heading and the intro line` | The eyebrow, the title and the subtitle |
| `shows a pill for each genre, with All active` | All / Indie-Folk / Pop / Electronic / Punk-Soul |
| `lists every track with its artist` | The artist names and the track titles |
| `a genre pill narrows the list` | Choosing "Electronic" shows only the artists whose genres match |
| `the share band invites artists to publish` | The "Share your sound" band and its button |
| `the mark is wider than it is tall` | The logo mark keeps its proportions |
| `the wordmark can be turned off` | The mark renders on its own without the "musika." text |

### Role matrix — 47 / 47 passed

`backend/scripts/role_matrix.py` exercises **every function in the role
table**, against the live API, with each role signing up fresh and the three
journeys interlocking the way they do in real life.

| Role | Functions checked | Result |
| --- | --- | --- |
| **musician** | Edit their profile · upload a photo · remove a photo · browse gigs · filter gigs by genre · apply with a message and demo link · see it under My applications · withdraw · apply again · see the invite under Invites · accept an invite · decline an invite · review the client | 18 / 18 |
| **client** | Post a gig · see their own gig · list their own gigs · edit their gig · post a second gig · view the applicants · accept an applicant · see the gig booked · mark it complete · review the musician · cancel a gig | 14 / 14 |
| **recruiter** | Browse the musician directory · filter the directory by genre · send an invite · track the invites they sent · send a second invite · see the musician's answer · cannot post a standard gig · see the recruiter dashboard | 9 / 9 |
| **guards** | A musician cannot post a gig · a recruiter cannot post a standard gig · a client cannot send invites · a musician cannot see applicants · a musician has no gigs of their own · My gigs needs a signed-in user · a client cannot apply to a gig · a stranger cannot review | 6 / 6 |

### Frontend role-function tests — 13 passed

`frontend/test/role_functions_test.dart` checks that each role's screen
actually offers the actions the table promises.

| Test | What it covers |
| --- | --- |
| `can apply with a message and a demo link` | The musician's apply form has all three fields |
| `can withdraw an application` | The Withdraw button on My applications |
| `can accept or decline an invite` | Both buttons on Invites |
| `can edit their profile and upload a photo` | The profile fields, the photo button and save |
| `is not offered a gig to manage` | My gigs is empty for a musician |
| `can manage their gigs` | My gigs lists the gig with Manage and Edit |
| `can see applicants, accept and reject them` | The owner's actions on a gig |
| `can accept or reject an applicant` | The buttons on each applicant |
| `cannot apply to a gig` | No apply form for a client |
| `can track the invites they sent` | A recruiter sees who they invited, and cannot answer it |
| `is offered to the venue and the musician` | The review button for the two participants |
| `is not offered to a stranger` | The review button is hidden from anyone else |
| `says so once you have reviewed` | The review button becomes a confirmation |

### Frontend reachability tests - 7 passed

`frontend/test/ui_gaps_test.dart` checks that a function in the role table is
not just present in the API but reachable by clicking. These are regressions
for gaps found in a role-by-role UI audit.

| Test | Gap it closes |
| --- | --- |
| `the narrow account menu still offers My gigs` | "My gigs" was missing from the compact client header below 900 px |
| `a musician footer does not offer the forbidden Post a gig link` | The footer offered a link the router would only bounce a musician away from |
| `a recruiter dashboard focuses on recruitment, not gig posting` | Recruiters no longer receive applicant/gig-posting actions; they see recruitment placement metrics instead |
| `a completed application offers a direct Review action` | Musicians had to guess that "View gig" led to the review form; a Completed filter and Review button now lead straight there |
| `All open gigs really filters on the server` | The button claimed to filter but only cleared the other filters; it now sends `status=open` |
| `View applicants on the dashboard opens My gigs` | The dashboard card sent the client to the public board instead of their own gigs |

The route guard tests in `access_test.dart` also cover `/gigs/mine` and
`/gigs/:id/review`: standard gig posting and management are client-only, the
review form requires a signed-in user, and musicians are allowed in for their
own reviews.

### Responsive tests — 45 passed

`frontend/test/responsive_test.dart` renders **every screen** at **four
viewport widths** (360×800, 390×844, 768×1024, 1440×900) for **all three
roles**. Flutter's test framework fails on a `RenderFlex` overflow, so this is
a hard guarantee rather than a visual check. The test loads the real bundled
Inter font first, because `flutter test` otherwise substitutes a wider
placeholder font and every measurement would be wrong.

This suite found six genuine layout bugs at phone width: the header bar, the
footer link row, the `Eyebrow` label, the hero rating line, the pagination
control on two screens, and the dashboard statistic cards.

---

## 5. Manual test cases

25 cases covering the core workflow, each business rule and the profile photo
feature were executed against the running system, and 5 more interface paths
from the design pass were verified by widget tests and golden renders.
**All 37 passed.** The full table with steps, expected results, actual
results and the pass/fail column is in `docs/manual-test-cases.md`.

---

## 6. Usability test

*To be completed by the student.* The complete kit is in
`docs/usability/` — the plan, the task scripts, the consent form, the
per-participant note sheet and a script that tabulates the results into the
summary table. All that is left is to hand it to five people and fill in the
sheets.

**Target:** at least 90 % task completion across 5–10 classmates using the
seeded demo accounts. Because the participants use fictional data only, no
personal information is collected.

---

## 7. Requirements coverage

| Specific objective (project plan §3) | Verified by |
| --- | --- |
| Secure registration and login for three roles | `test_auth.py` (7), `acceptance.py` |
| Searchable gig board and musician directory | `test_gigs.py`, `test_musicians.py` |
| Accepting one applicant books the gig and rejects the others in one transaction | `test_applications.py`, `acceptance.py`, TC-04 |
| Recruiters can send invites that musicians accept or decline | `test_invites.py`, `acceptance.py`, TC-08 |
| Participants review each other after completion and the average rating updates | `test_reviews.py`, `acceptance.py`, TC-07 |
| A dashboard for each role | `test_dashboard.py` |
| Verified with automated tests and a classroom usability test | this report; the usability kit is in `docs/usability/`, results pending |

---

## 8. Clean-setup verification

The project plan requires that "all automated tests pass on a clean setup" and
that a clean-setup run is done "following the README step by step".
`scripts/clean_setup_check.py` performs that run **against the artefact that is
actually submitted**, not against the working copy:

1. Builds the submission package (`scripts/package_submission.py`)
2. Unpacks it into a scratch directory
3. Creates a **brand-new, empty** database
4. Creates a **fresh virtualenv** and installs the requirements from scratch
5. Copies `.env.example` to `.env`, pointing at the new database
6. Runs `alembic upgrade head` on the empty database
7. Runs `python -m app.seed`
8. Runs the whole test suite
9. Starts the API on a scratch port and runs both acceptance scripts
10. Runs `flutter pub get` and `flutter build web`

**Result: 24/24 steps passed.** The submitted package installs, migrates,
seeds, tests, serves and builds on a machine that has never seen it.

### A real bug this found

The first clean-setup run failed at step 9. The cause was a genuine defect in
the project, not in the check:

`backend/tests/conftest.py` chose the test database with
`os.environ.setdefault("DATABASE_URL", ".../musika_test")`. Because the test
fixture drops and recreates every table, that meant that **exporting
`DATABASE_URL` in a shell was enough to make the test suite wipe the
development database** — destroying the seeded demo data. The clean-setup run
hit exactly this: pytest emptied the seeded database, so the acceptance script
then failed to log in.

The fix was to make the test database *mandatory* rather than a default:

```python
os.environ["DATABASE_URL"] = os.environ.get(
    "TEST_DATABASE_URL",
    "postgresql+asyncpg://postgres:postgres@localhost:5432/musika_test",
)
```

This was verified by running the suite with `DATABASE_URL` exported at the
development database and confirming the seeded row counts were unchanged
afterwards.

A second, less obvious defect was found by the same run: the check asserted
that the built web bundle contained no reference to `gstatic.com`. That
assertion was wrong — Flutter keeps the CDN URL in the bootstrap source and
only uses it on the branch that `useLocalCanvasKit` disables. The check now
asserts the two things that actually matter: that `canvaskit.wasm` is present
in the bundle, and that the bootstrap sets `"useLocalCanvasKit": true`. A
browser run confirms the effect: the served bundle makes **zero external
requests** and loads CanvasKit and the Inter font from its own origin.

### A third defect: deep links did not work

Adding the profile photo meant checking how the photo URL is resolved, and
that turned up a bigger problem with the routing.

Flutter's web engine reports `/` as the initial route whenever the document
has a `<base href>` element — which every Flutter web app has — so the app
**always booted on the home page**, no matter what URL the browser was
opened at. The server rewrite rules in the project (`web/_redirects`,
`netlify.toml`, `vercel.json`, `render.yaml`, and the local
`scripts/serve_web.py` preview server) all exist to make path URLs such as
`/gigs` and `/dashboard` work, but the application was never asking for
them.

Two things were wrong:

1. The app was using Flutter's default **hash** URL strategy, so its own
   navigation produced `/#/gigs` rather than `/gigs`. The rewrite rules were
   therefore pointless.
2. Even with the hash strategy, an address bar pointing at `/gigs` was
   ignored on load, because the engine's initial route was always `/`.

The fix is `usePathUrlStrategy()` in `frontend/lib/main.dart`, which is a
no-op on platforms that are not the web. The app now uses the browser's
pathname for its route, so:

- `/gigs`, `/musicians`, `/dashboard` and `/musicians/:id` open the screen
  they name;
- the rewrite rules finally do what they were written to do;
- and a browser refresh keeps the participant on the same screen, which
  matters for the usability test.

This was confirmed in a real browser: opening `/musicians` now loads the
musician directory (it asks the API for `/musicians?limit=12`, the
directory's own request) rather than the home page (which asks for
`/musicians?limit=8`), and opening `/dashboard` while signed out redirects
to `/login`.

---

## 9. Known limitations of the test suite

- The acceptance scripts and the feature audit need a running API and a
  seeded database; they are not part of `pytest` because they test over HTTP
  rather than in-process.
- The rate limiter is per-process, so the limiter tests assert behaviour within
  one process rather than across a distributed deployment.
- There is no load or performance testing. The system is designed for the
  scale of a classroom demonstration, not production traffic.
- There is no automated browser (end-to-end UI) test. The frontend tests are
  widget-level; the screens were additionally checked by loading every route
  in a real browser (all 13 routes mount with **zero console errors and zero
  failed requests**), but clicking through every form in an automated browser
  was not part of the suite. The forms themselves are covered by the widget
  tests, which assert the exact requests the screens make.
- `flutter test` mocks the HTTP client, so the front end cannot be tested
  against the live API from inside a widget test. That is why the live checks
  live in the backend scripts, which use the real network.
