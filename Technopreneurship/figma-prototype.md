# Musika — Figma Prototype

The clickable Figma prototype is built in Musika's own dark + mint visual
identity. It complements the live Flutter app and follows the screen map in
`figma-screen-map.md`.

- **Musician Make app:** https://www.figma.com/make/LJMPh39w5I0JpkPFPJD6sB
- **Client / venue Make app:** https://www.figma.com/make/fO41tqoWclWqrKj2zVmzWc
- **Recruiter Make app:** https://www.figma.com/make/puzPH7PYx2bscZNxUUFnl0
- **Design file:** https://www.figma.com/design/GPaabOHkMwDXeRqhVrvf6c
- **Default page:** `Musika` — one 390 × 844 marketplace screen
- **Full flow:** `Full flow (archive)` — the original 25-frame build and guide

## Interactive musician app (Figma Make)

`musika-app/index.html` is imported as a Figma Make app. It is one phone screen
with a working bottom nav:

- Dashboard is the default view: next gig, stats, applications and recommended gigs.
- Gigs, Search, Applications and Profile switch instantly with a short fade/slide.
- Gig cards open a slide-up sheet; Apply now transitions to an application-sent state.
- Filter chips animate; saved gigs toggle their heart state.
- No external data, accounts or payments are used.

The Figma Make import is accepted and the preview is building. The source stays
local in `Technopreneurship/musika-app/` so it can be updated and re-imported.

## Interactive client / venue app (Figma Make)

`musika-client-app/index.html` is a separate Make app with its own link:

- **Client / venue app:** https://www.figma.com/make/fO41tqoWclWqrKj2zVmzWc

It opens on the venue dashboard with the Founding Venue Pass, open-gig stats, a
“needs your reply” card and the venue’s gigs.

- Bottom nav: Dashboard, Gigs, Applicants, Search and Profile.
- Clients post a gig through a slide-up form and see a “Your gig is live” state.
- Applicants can be viewed, declined or accepted through a confirmation sheet
  that ends in “Gig booked”.
- Search finds musicians and sends direct invitations.
- The venue profile shows its pass, rating and account settings.

The client app deliberately keeps standard gig posting client-only. Bulk Talent
Search remains a recruiter tool.

## Interactive recruiter app (Figma Make)

`musika-recruiter-app/index.html` is a third, separate Make app:

- **Recruiter app:** https://www.figma.com/make/puzPH7PYx2bscZNxUUFnl0

It opens on the recruiter workspace with placement stats, a Bulk Talent Search
call-to-action and recruitment placement cards.

- Bottom nav: Dashboard, Placements, Bulk Search, Invitations and Profile.
- Placements can be opened, shortlisted or created through a slide-up form.
- Bulk Search shows one-time packages and an order sheet.
- Creating an order ends at **Payment pending**; search credits unlock only
  after admin verification, never with a fake paid state.
- Invitations show Sent, Viewed and Accepted statuses.

Recruiters do not post standard gigs in this app. Standard posting stays with the
client / venue app.

## Default single-screen page

The file opens on a single mobile screen: top bar, greeting, search, category
chips, open gigs, featured musicians, venues hiring now and bottom navigation.
This mirrors the single-screen presentation of the reference Figma Make file.

Micro-transitions on this screen (chip state, save toggle and nav state) are not
wired yet. The Figma Starter MCP quota was reached immediately after the page
was created.

## Archived prototype flows

| Flow | Starts at | Covers |
| --- | --- | --- |
| Musician · discover and apply | 01 Home / Discover | Home, gig board, gig detail, apply sheet, application sent, musician profile, invite sent |
| Client · post and hire | 08 Client dashboard | Dashboard, post gig, gig posted, applicants, gig booked |
| Recruiter · bulk search | 13 Recruiter dashboard | Recruiter dashboard, packages, order, pending payment, search session, shortlist, comparison, invitations |
| Admin · verify payments | D1 Admin monetization | Pending payments table and verified state |

## Mobile frames — 390 × 844

| # | Frame | Node |
| ---: | --- | --- |
| 01 | Home / Discover | `5:2` |
| 02 | Gig board | `5:99` |
| 03 | Gig detail | `5:189` |
| 04 | Apply sheet | `10:83` |
| 05 | Application sent | `10:103` |
| 06 | Musician profile | `5:246` |
| 07 | Invite sent | `10:127` |
| 08 | Client dashboard | `5:311` |
| 09 | Post gig form | `10:151` |
| 10 | Gig posted | `10:191` |
| 11 | Applicants | `10:214` |
| 12 | Gig booked | `10:279` |
| 13 | Recruiter dashboard | `11:101` |
| 14 | Bulk search home | `11:172` |
| 15 | Order summary | `11:245` |
| 16 | Payment pending | `11:274` |
| 17 | Admin monetization (mobile) | `11:302` |
| 18 | Payment verified | `11:382` |
| 19 | Bulk search session | `12:110` |
| 20 | Shortlist | `12:167` |
| 21 | Comparison | `12:211` |
| 22 | Shortlist confirm | `12:276` |
| 23 | Invitation form | `12:315` |
| 24 | Invitations sent | `12:343` |
| 25 | Invitation statuses | `12:370` |

## Desktop frames — 1440 × 1024

| Frame | Node |
| --- | --- |
| D1 Admin monetization | `13:125` |
| D2 Recruiter bulk search | `16:125` |

## Interaction notes

- Gig cards on 01 and 02 open 03.
- Apply, submit, post, accept, purchase, compare, invite and back controls are
  wired as click-throughs.
- Bottom navigation and back bars navigate between sections.
- Bulk-search orders stop at **16 Payment pending**. Only the admin Verify
  action reaches **18 Payment verified**, so the prototype never shows a fake
  paid state.
- Phase 3 booking fee is visible in the admin controls but disabled by default.
- Recruiter screens use recruitment placements and Bulk Talent Search; they do
  not expose standard client gig posting.

## Design system

- Colour variables: `Musika / Color` (background, surface, card, border, text,
  muted, mint accent, warning, danger).
- Text styles: `Display/32`, `Title/24`, `Heading/18`, `Body/14`,
  `Body Strong/14`, `Label/12`, `Caption/11`.
- Reusable components: buttons, filter chips, search field, gig card, musician
  card, stat card, avatar, status pills, package card, payment notice, progress
  bar and empty state.
