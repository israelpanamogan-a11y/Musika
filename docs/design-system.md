# Musika design system

The visual language lives in `frontend/lib/core/theme/musika_theme.dart` and
`frontend/lib/core/widgets/`. Everything else consumes the tokens.

## Tokens

| Token | Value | Use |
| --- | --- | --- |
| `bg` | `#080A09` | Page canvas (near-black, faintly green) |
| `surface` / `card` | `#0E1211` / `#0F1312` | Cards and panels |
| `panel` | `#111614` | Inputs, secondary panels |
| `border` / `borderSoft` | `#1D2422` / `#151B19` | Hairlines |
| `accent` | `#00E5A0` | The one brand colour — CTA, links, active states |
| `accentHover` | `#00C784` | Hover |
| `accentInk` | `#00281A` | Text on accent |
| `mint` | `#E9F5EE` | The inverted "gigs" band |
| `amber` | `#E8A33D` | Gig-card border on the light band |
| `blue` | `#3B72E8` | Circular arrow action on the light band |
| `text` / `muted` / `muted2` | `#F6F9F8` / `#8B9691` / `#5D6A65` | Text ramp |

Rule: **one accent colour.** If something is green, it is interactive.

## The mark

`frontend/lib/core/widgets/musika_logo.dart` paints the logo, so it stays
crisp at any size and picks up the accent colour.

- **The mark** is an "M" drawn as a waveform: one thick rounded stroke
  (the two legs, and the diagonal between them) flanked by six level bars
  that grow towards the letter. The two inside corners carry a dark green
  gradient, which is what gives the mark its depth.
- **The wordmark** is "musika" in Inter 700 with the dot in the accent
  colour. `MusikaLogo(showWordmark: false)` gives the mark on its own.

The mark is drawn in a fixed 890 × 395 space and scaled, so its proportions
never change with the size it is used at.

## Typography

Inter, bundled as a **variable font** (`frontend/assets/fonts/Inter-Regular.ttf`,
wght 100–900). Weights are applied with `fontVariations`, not `fontWeight`, so
one file covers the whole scale:

```dart
Text('Hello', style: TextStyle(fontSize: 16)).withWeight(FontWeight.w600)
```

`MusikaType.withWeight()` in `musika_theme.dart` is the helper. The theme's
`textTheme` already carries it, so plain `Text` widgets inherit Inter and the
right weight.

Scale: display 64/52 · headline 40/30/24 · title 20/16/14 · body 16/14.5/13 ·
label 14/12/11. Large headlines use tight tracking (`-1.1` to `-2.2`) and
leading ~1.02.

## Page anatomy

```
AppShell  (core/widgets/app_shell.dart)
├── header          sticky, "M" mark + wordmark + centre nav + Log in / Join Musika
├── page content    scrolls
└── SiteFooter      logo, 3 link columns, bottom bar (scrolls with content)
```

The header follows the reference's order: **Find gigs**, **Musicians**,
**Dashboard**, then the role's own links (**My applications**, **My gigs**),
**My profile**, and **Invites** for a recruiter. A venue or label also gets a
mint **Post gig** pill on the right. A guest sees **Hire musicians**, **Find
gigs** and **Discover music**, then **Log in** / **Join Musika**.

Inner pages use `PageHead` (eyebrow + headline + subtitle + optional action)
inside `pagePadding()` — a centred column capped at 820 px (1240 on the
landing page, 1180 on Discover music) — so every screen opens the same way.
The mint `SoundWave` sits beside the headline and hides below 700 px, or when
the head carries an action.

## Components

| Component | File | Use |
| --- | --- | --- |
| `StatusChip` | `musika_widgets.dart` | Uppercase status pill with a leading dot |
| `FilterPill` | `filter_pill.dart` | Filter with its count; a filter with no matches is hidden |
| `UserAvatar` | `musika_widgets.dart` | Photo or initials; `ring: true` adds the thin mint ring |
| `DangerButton` | `musika_widgets.dart` | Red-tinted outlined pill for cancel / reject / withdraw |
| `SoundWave`, `SparkLine` | `decorations.dart` | Painted waveform and spark-line decorations |
| `accentGlow()` | `decorations.dart` | The mint glow under primary buttons and lifted cards |
| `ArtTile` | `home/widgets/art_tile.dart` | Gradient artwork; `rings: true` draws vinyl grooves |
| `HoverLift` | `musika_widgets.dart` | The 3 px hover rise + click press used on clickable cards |
| `RevealFade` | `musika_motion.dart` | Fades, lifts and softens a block into place once |
| `TiltOnHover` | `musika_motion.dart` | Tilts artwork toward the pointer (max 5°) |
| `HoverScale` | `musika_motion.dart` | Grows a button or link by 3% on hover |

Buttons: `ElevatedButton` is the primary action (mint, pill, accent glow);
`OutlinedButton` is secondary (panel fill, hairline border); `DangerButton`
destroys. Cards use an 18 px radius and a `#1D2422` hairline.

## Motion

Motion is short and directional, never decorative for its own sake.

- **Page changes** are a connected crossfade without a dip. The header is a
  persistent `ShellRoute` shell, so only the page body and footer move: the new
  body fades in over the current one (which stays fully opaque underneath)
  while moving about 1.5% of the viewport width, over 350 ms
  (`musikaTransitionPage` in `core/router/app_router.dart`), reversing in
  200 ms. There is no scale, so the page does not read as a new tab or card
  appearing. Nothing fades to the canvas in between, so there is no flash.
  Every route uses the same transition, so the web build feels identical on
  every browser and operating system rather than inheriting the platform's
  default zoom.
- **Header links** have one shared soft green box behind the active label
  (10 px radius, 12% mint). It slides between tabs in 300 ms; hovering an
  inactive link only lightens its text.
- **Cards** rise 3 px on hover and press down on click (`HoverLift`), used on
  gig cards, artist cards and the homepage talent wall.
- **Artwork** tilts toward the pointer by up to 5° and grows 1% while hovered
  (`TiltOnHover`) — the hero card, talent-wall portraits and song covers. It
  is a compositor transform, so it never re-lays-out the grid.
- **Buttons** grow 3% on hover (`HoverScale`) — page-head actions, the hero
  call-to-action pair, the join band and pricing plan buttons.
- **Page content** enters once with a 520 ms reveal: 18 px rise, 8 px blur and
  a fade, sequenced 0 → 70 → 140 ms down a page head (`RevealFade`). Content
  that is already on screen when a page loads is never re-animated.
- **Reduced motion**: when the OS asks for it (`MediaQuery.disableAnimations`),
  route changes, hover lifts, tilts, scales and reveals resolve instantly and
  the decorative blur is not built at all.

## Homepage sections

`frontend/lib/features/home/sections/` — one file per band:

| File | Band |
| --- | --- |
| `hero_section.dart` | "Find your / mix." headline + featured-artist card with float chips |
| `search_section.dart` | `SoundSearchPanel` — sound + place, explore button, genre pills |
| `talent_section.dart` | Section header with a pill action + `MusicianCard` |
| `gigs_band.dart` | Full-bleed mint "live opportunities" band |
| `songs_band.dart` | Track wall + full-bleed mint join band |

The search panel and the genre pills both leave for `/musicians` with query
parameters (`q`, `location`, `genre`), which the directory seeds its filters
from.

## Placeholder artwork

Uploaded profile photos are real. Song artwork is still a placeholder until
audio hosting: `ArtTile` draws a gradient with vinyl grooves, and `SongCard`
lays a waveform and a centred play button over it. Swapping in real images
means replacing `ArtTile` with `Image.network`.

## Visual regression

`frontend/tool/` holds one render tool per group of screens:

| Tool | Renders |
| --- | --- |
| `render_preview.dart` | Home, header, footer, gig board, login, phone width |
| `render_pages.dart` | Gig detail (apply / applicants / booked), post gig, review, musicians, musician profile, songs, applications, invites |
| `render_dashboard.dart` | The three dashboards and the notification panel |
| `render_auth_pages.dart` | Login, sign-up, forgot / reset password and their sent states |
| `render_profile.dart` | Musician and venue profiles |

```powershell
cd frontend
flutter test tool/render_preview.dart --update-goldens   # regenerate baselines
```

Output lands in `frontend/tool/preview/`. The tools are intentionally
**outside** `test/` so they do not run in the normal `flutter test` pass.
