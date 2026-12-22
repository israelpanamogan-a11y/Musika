# Musika — Manual test cases

Thirty-seven cases covering the core workflow, every business rule in the
project plan, the profile photo feature, and the interface paths added in the
design pass. Cases TC-01 to TC-32 were executed against
the running system (`uvicorn app.main:app --reload --port 8001` with the
seeded database), and the **Actual result** column below is the recorded
output, not an expectation. TC-33 to TC-37 were verified through the
corresponding widget tests and by rendering the screen and comparing it with
the mockup.

**Environment:** Windows 11 · Python 3.12 · PostgreSQL 16 · Flutter 3.47
· API on `http://127.0.0.1:8001` · database `musika_api`.

**Result summary: 37 / 37 passed.**

| ID | Steps | Expected result | Actual result | Result |
| --- | --- | --- | --- | --- |
| TC-01 | Sign up as musician, client and recruiter | HTTP 201 for all three; account created and logged in | musician=201, client=201, recruiter=201 | **PASS** |
| TC-02 | Musician applies to an open gig | HTTP 201; application created with status `pending` | HTTP 201, status=pending | **PASS** |
| TC-03 | Apply to own gig; then apply twice to the same gig | Both rejected — 403 forbidden and 409 conflict | own gig HTTP 403 (forbidden); duplicate HTTP 409 (conflict) | **PASS** |
| TC-04 | Two musicians apply; client accepts one | Gig becomes `booked`; the other application becomes `rejected` | gig=booked, other application=['rejected'] | **PASS** |
| TC-05 | A different client tries to accept an applicant | Blocked with 403 forbidden | HTTP 403 (forbidden) | **PASS** |
| TC-06 | Leave a review before the gig is completed | Blocked with 409 conflict | HTTP 409 (conflict) | **PASS** |
| TC-07 | Both sides leave a review after completion | Both reviews saved; the musician's average rating updates | reviews HTTP 201 and 201; average=5.0 from 1 review | **PASS** |
| TC-08 | Recruiter sends a second invite while one is pending | Blocked with 409 conflict | first HTTP 201; duplicate HTTP 409 (conflict) | **PASS** |
| TC-09 | Log out, then reuse the old refresh token | Rejected with 401 invalid_token | HTTP 401 (invalid_token) | **PASS** |
| TC-10 | Request a password reset and inspect what is stored | Only a 64-character SHA-256 hash is stored, never the token | stored token_hash is 64 characters | **PASS** |
| TC-11 | Log in with a wrong password | Rejected with 401 invalid_credentials | HTTP 401 (invalid_credentials) | **PASS** |
| TC-12 | Filter the gig board by genre | Only matching gigs are returned | 3 gigs match genre=Acoustic | **PASS** |
| TC-13 | Search the musician directory with a text query and a maximum rate | Matching musicians are returned, each within the rate limit | 9 match; rates = 0.00, 5000.00, 2000.00, 3800.00, 4500.00 | **PASS** |
| TC-14 | A client opens the musician-only profile endpoint | Blocked with 403 forbidden | HTTP 403 (forbidden) | **PASS** |
| TC-15 | Open the dashboard without logging in | Blocked with 401 not_authenticated | HTTP 401 (not_authenticated) | **PASS** |
| TC-16 | A different client edits another client's gig | Blocked with 403 forbidden | HTTP 403 (forbidden) | **PASS** |
| TC-17 | Musician withdraws an application, then tries again | First withdraw succeeds; the second is rejected with 409 | first HTTP 200 (withdrawn); second HTTP 409 | **PASS** |
| TC-18 | Client cancels a gig that has a pending application | The gig becomes `cancelled` and the pending application is rejected | gig=cancelled, application=['rejected'] | **PASS** |
| TC-19 | Cancel a gig that is already completed | Rejected with 409 conflict | HTTP 409 (conflict) | **PASS** |
| TC-20 | Submit a review with a rating outside 1–5 | Rejected with 422 validation_error | HTTP 422 (validation_error) | **PASS** |
| TC-21 | Upload a valid PNG as a profile photo | HTTP 200; the photo is stored and served back | HTTP 200, photo_url=/uploads/photos/<user>/<uuid>.png; GET on it returns 200 image/png | **PASS** |
| TC-22 | Upload a text file renamed to `.png` | Rejected with 415 unsupported_media_type | HTTP 415 (unsupported_media_type) | **PASS** |
| TC-23 | Upload a file larger than 2 MB | Rejected with 413 file_too_large | HTTP 413 (file_too_large) | **PASS** |
| TC-24 | Upload a photo whose filename is `../../../../etc/passwd.png` | The upload succeeds but the stored name is server-generated; nothing is written outside the upload folder | HTTP 200; photo_url contains no `..` | **PASS** |
| TC-25 | Upload a photo without logging in | Rejected with 401 not_authenticated | HTTP 401 (not_authenticated) | **PASS** |
| TC-26 | Withdraw an application, then apply to the same gig again | The same application is re-opened as pending with the new message — not a second application | HTTP 201, status=pending, same application id, total applicants still 1 | **PASS** |
| TC-27 | Open "My gigs" as a client | Only the gigs that account posted are listed | HTTP 200, total = the gigs it posted | **PASS** |
| TC-28 | Open a completed gig you were not part of | The review button is not offered | HTTP 200, can_review=false | **PASS** |
| TC-29 | At 800 px wide, open the account menu as a client, then as a recruiter | The client sees "My gigs" and "Post gig"; the recruiter sees recruitment and bulk-search links instead | Client menu items open; recruiter is redirected away from `/gigs/new` and `/gigs/mine` | **PASS** |
| TC-30 | Click "View applicants" on the client dashboard | The browser goes to My gigs, not the public board | `/gigs/mine` | **PASS** |
| TC-31 | Open a completed gig under My applications | A "Completed" filter and a direct "Review" button are shown | Filter count 1; Review opens `/gigs/:id/review` | **PASS** |
| TC-32 | Click "All open gigs" on the gig board | Only open gigs are requested and shown; the button becomes "All gigs" | `GET /gigs?status=open` | **PASS** |
| TC-33 | On the home page, enter a sound and a place in the search panel, then press "Explore musicians" | The musician directory opens with both filters already applied | `/musicians?q=...&location=...`; both fields populated; only matches listed | **PASS** |
| TC-34 | On the home page, click the "Jazz & soul" genre pill | The directory opens filtered to that genre | `/musicians?genre=Jazz`; genre dropdown shows Jazz | **PASS** |
| TC-35 | Open the bell, then click "Mark all read" | The badge clears for the rest of the session; the activity list stays readable | Badge gone; panel still lists the same activity | **PASS** |
| TC-36 | Sign in as a venue or label, then open My profile | The organisation form is shown (name, location, about, photo) with no artist rate or genre fields; saving persists | Organiser form; changes visible after reload | **PASS** |
| TC-37 | Open Discover music and click "Publish a song" in the page header | The sign-up screen opens; the button is not at the bottom of the page | `/signup`; "Publish a song" sits beside the headline | **PASS** |

## How to re-run these

The cases above were driven by a script against the live API. To reproduce
them by hand, start the system and work through the table — each row maps to
one visible action in the interface:

| Case | Where to see it in the UI |
| --- | --- |
| TC-01 | Sign-up screen, role dropdown |
| TC-02, TC-03 | Gig board → open gig → Apply |
| TC-04, TC-05 | Gig detail (as owner) → View applicants → Accept |
| TC-06, TC-07 | Gig detail → Leave a review |
| TC-08 | Musician directory (as recruiter) → Invite this musician |
| TC-09 | Log out, then replay the previous request |
| TC-10 | Request a reset, then inspect `password_reset_tokens` in the database |
| TC-11, TC-14, TC-15 | Sign-in screen / any protected page |
| TC-12, TC-13 | Gig board and musician directory filter rows |
| TC-16 | Gig detail (as a different client) → Edit |
| TC-17 | My applications → Withdraw |
| TC-18, TC-19 | Gig detail (as owner) → Cancel gig |
| TC-20 | Review screen, star rating |
| TC-21, TC-22, TC-23, TC-24, TC-25 | Profile screen → "Upload photo" (or Dashboard → "Your photo" for a client or recruiter) |
| TC-26 | My applications → Withdraw, then apply to the same gig again |
| TC-27, TC-28 | Top bar → My gigs, then open a completed gig you were not part of |
| TC-29 | Narrow window → account menu |
| TC-30 | Dashboard → Needs your reply → View applicants |
| TC-31 | My applications → Completed → Review |
| TC-32 | Find gigs → All open gigs |
| TC-33 | Home → "What's your sound? Where?" panel → Explore musicians |
| TC-34 | Home → genre pills under the search panel |
| TC-35 | Bell → Mark all read |
| TC-36 | Sign in as `sunset@bar.ph`, then My profile |
| TC-37 | Discover music → Publish a song (page header) |

## Usability test (to be completed by the student)

The plan calls for 5–10 classmates to complete three tasks with the demo
accounts, plus a short questionnaire. This is the one evaluation activity that
requires people rather than code.

**The complete kit is in [`docs/usability/`](usability/README.md):**

| File | What it is |
| --- | --- |
| [`usability/01-plan.md`](usability/01-plan.md) | Objectives, method, who to recruit, metrics, ethics, how to analyse the results |
| [`usability/02-tasks.md`](usability/02-tasks.md) | The task scripts to read aloud, with the success criteria for each |
| [`usability/03-consent-form.md`](usability/03-consent-form.md) | Consent form and what happens to the notes |
| [`usability/04-note-sheet.md`](usability/04-note-sheet.md) | The sheet to write on during the session |
| [`usability/05-sus-questionnaire.md`](usability/05-sus-questionnaire.md) | The 10-item SUS form and the scoring, with a worked example |
| [`scripts/usability_report.py`](../scripts/usability_report.py) | Turns the filled-in spreadsheets into the results table |

**To run it:** fill in `usability/results/tasks.csv` and
`usability/results/sus.csv` with your own results, then run

```bash
python scripts/usability_report.py
```

and paste the summary it prints into the table below.

**Participants:** ___ / 5–10 · **Date:** __________

| Task | Participant | Completion time | Completed? | Notes / what was confusing |
| --- | --- | --- | --- | --- |
| Post a gig (client) | | | | |
| Apply for a gig and get accepted (musician + client) | | | | |
| Leave a review after a completed gig | | | | |

**Completion rate:** ___ % (target ≥ 90 %)

**SUS questionnaire.** The standard System Usability Scale is 10 statements
scored 1–5 (strongly disagree → strongly agree). Odd-numbered items are
positive and even-numbered are negative; the score is
`(sum of (item-1) for odd items + sum of (5-item) for even items) × 2.5`,
giving 0–100. A score of **68 is the accepted average**; above 80 is good.

| # | Statement | Score (1–5) |
| --- | --- | --- |
| 1 | I would like to use this system frequently | |
| 2 | I found the system more complex than I expected | |
| 3 | I thought the system was easy to use | |
| 4 | I think I would need technical support to use this system | |
| 5 | I found the various features well integrated | |
| 6 | I thought there was too much inconsistency in this system | |
| 7 | I would imagine most musicians would learn to use it quickly | |
| 8 | I found the system awkward to use | |
| 9 | I felt confident using the system | |
| 10 | I would need to learn a lot before I could get the system right | |

**SUS score:** ___ / 100

**Qualitative findings** (what almost stopped a participant, and the top three
things to improve):

1.
2.
3.
