# Musika — Figma Prototype Screen Map

Use this as the frame and connection checklist when building or generating the
Figma prototype.

## Mobile frames — 390 × 844

| # | Frame | Main action | Connects to |
| ---: | --- | --- | --- |
| 01 | Home / Discover | Gig card | 03 Gig detail |
| 02 | Gig board | Filter / card | 03 Gig detail |
| 03 | Gig detail — musician | Apply now | 04 Apply sheet |
| 04 | Apply sheet | Submit | 05 Application sent |
| 05 | Application sent | Back to gigs | 02 Gig board |
| 06 | Musician profile | Invite | 07 Invite sent |
| 07 | Invite sent | Done | 06 Musician profile |
| 08 | Client dashboard | Post a gig | 09 Post gig |
| 09 | Post gig form | Post gig | 10 Gig posted |
| 10 | Gig posted | View applicants | 11 Applicants |
| 11 | Applicants | Accept | 12 Gig booked |
| 12 | Gig booked | Back to dashboard | 08 Client dashboard |
| 13 | Recruiter dashboard | Open bulk search | 14 Bulk search home |
| 14 | Bulk search home | Purchase Package | 15 Order summary |
| 15 | Order summary | Create order | 16 Payment pending |
| 16 | Payment pending | Done | 14 Bulk search home |
| 17 | Admin monetization | Verify payment | 18 Payment verified |
| 18 | Payment verified | Back | 14 Bulk search home |
| 19 | Bulk search session | Filters / results | 20 Shortlist |
| 20 | Shortlist | Compare | 21 Comparison |
| 21 | Comparison | Close | 20 Shortlist |
| 22 | Shortlist | Send invitations | 23 Invitation form |
| 23 | Invitation form | Send | 24 Invitations sent |
| 24 | Invitations sent | Done | 25 Invitation statuses |
| 25 | Invitation statuses | Back | 19 Bulk search session |

## Desktop frame — 1440 × 1024

| # | Frame | Purpose |
| ---: | --- | --- |
| D1 | Admin monetization | Phase status, growth metrics, revenue, Phase 3 controls, pending bulk payments |
| D2 | Recruiter bulk search desktop | Filters, results table and shortlist side panel |

## Component set

Create reusable components for:

- bottom navigation
- search field
- filter chip
- gig card
- musician card
- package card
- stat card
- empty state
- primary button
- secondary button
- danger button
- status pill
- payment pending notice
- progress bar
- modal / bottom sheet
- top bar
- avatar

## Prototype states to include

- default
- hover
- pressed
- disabled
- loading
- empty
- success
- error
- payment pending
- payment verified

## Design constraints

- Use Musika's own dark + mint visual language.
- Use 8 px spacing increments.
- Keep body text at 14–16 px.
- Keep one primary action per screen.
- Do not copy CabadBuy.
- Do not show a fake paid state.
