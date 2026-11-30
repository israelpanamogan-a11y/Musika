import 'package:flutter/material.dart';

import '../../../core/theme/musika_theme.dart';
import '../../../core/widgets/decorations.dart';
import '../../../core/widgets/musika_motion.dart';
import '../widgets/art_tile.dart';

/// The hero: the oversized "Find your mix." headline on the left, the
/// featured-artist card on the right, exactly as the reference sets it.
class HomeHero extends StatelessWidget {
  final String headlineName;
  final String headlineRole;
  final String headlineLocation;
  final VoidCallback onFindMusician;
  final VoidCallback onPostGig;
  const HomeHero({
    super.key,
    required this.headlineName,
    required this.headlineRole,
    required this.headlineLocation,
    required this.onFindMusician,
    required this.onPostGig,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth > 900;
        final size = wide ? 84.0 : 48.0;

        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RevealFade(
              blur: 3,
              offset: 10,
              child: const Eyebrow(
                'Independent spirit. Endless possibilities.',
              ),
            ),
            const SizedBox(height: 24),
            RevealFade(
              delay: const Duration(milliseconds: 90),
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Find your\n'),
                    TextSpan(
                      text: 'mix.',
                      style: TextStyle(color: MusikaColors.accent),
                    ),
                  ],
                ),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: size,
                  fontWeight: FontWeight.w700,
                  letterSpacing: wide ? -3.2 : -2.0,
                  color: MusikaColors.text,
                  height: 1.0,
                ),
              ),
            ),
            const SizedBox(height: 24),
            RevealFade(
              delay: const Duration(milliseconds: 200),
              blur: 4,
              offset: 14,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: const Text(
                  'The home for people who make music, and the people who hire them.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15.5,
                    height: 1.65,
                    color: MusikaColors.muted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            RevealFade(
              delay: const Duration(milliseconds: 300),
              blur: 2,
              offset: 10,
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  HoverScale(
                    child: ElevatedButton.icon(
                      onPressed: onFindMusician,
                      icon: const Icon(Icons.arrow_outward, size: 15),
                      label: const Text('Find a musician'),
                    ),
                  ),
                  HoverScale(
                    child: OutlinedButton(
                      onPressed: onPostGig,
                      child: const Text('Post a gig'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final card = RevealFade(
          delay: const Duration(milliseconds: 140),
          blur: 6,
          offset: 24,
          child: _FeaturedCard(
            name: headlineName,
            role: headlineRole,
            location: headlineLocation,
            showChips: wide,
          ),
        );

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 11, child: copy),
              const SizedBox(width: 52),
              Expanded(flex: 10, child: card),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [copy, const SizedBox(height: 34), card],
        );
      },
    );
  }
}

/// The dark panel with the vinyl wash, the floating "New invite" and "You got
/// the gig" chips, and the waveform floor.
class _FeaturedCard extends StatelessWidget {
  final String name;
  final String role;
  final String location;
  final bool showChips;
  const _FeaturedCard({
    required this.name,
    required this.role,
    required this.location,
    required this.showChips,
  });

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      TiltOnHover(
        child: AspectRatio(
          aspectRatio: 1.0,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: LayoutBuilder(
              builder: (context, c) => Stack(
                fit: StackFit.expand,
                children: [
                  const ArtTile(
                    variant: 0,
                    radius: BorderRadius.zero,
                    rings: true,
                  ),
                  // The giant initial the reference washes into the artwork.
                  Positioned(
                    right: 26,
                    top: -22,
                    child: Text(
                      name.trim().isEmpty ? '' : name.trim()[0].toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 190,
                        fontWeight: FontWeight.w700,
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.07),
                      ),
                    ),
                  ),
                  // A soft mint reflection over the top-right of the artwork.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.85, -0.85),
                        radius: 0.85,
                        colors: [Color(0x3300E5A0), Color(0x0000E5A0)],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 16,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: MusikaColors.accent,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: accentGlow(opacity: 0.35, blur: 24),
                      ),
                      child: const Text(
                        'MEET YOUR NEXT HEADLINER',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                          color: MusikaColors.accentInk,
                        ),
                      ),
                    ),
                  ),
                  // Centre the 60 px button on the same point as the painted grooves.
                  Positioned(
                    left: c.maxWidth / 2 - 30,
                    top: c.maxHeight * kArtRingCenterY - 30,
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: MusikaColors.accent,
                        shape: BoxShape.circle,
                        boxShadow: accentGlow(opacity: 0.45, blur: 34),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        size: 32,
                        color: MusikaColors.accentInk,
                      ),
                    ),
                  ),
                  // Waveform floor, just above the name block.
                  Positioned(
                    left: 18,
                    right: 18,
                    bottom: 86,
                    child: SoundWave(
                      width: 210,
                      height: 40,
                      bars: 38,
                      color: Colors.white.withValues(alpha: 0.42),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(20, 44, 20, 18),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0x00000000), Color(0xD9080A09)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.6,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: MusikaColors.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '$location · $role',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12.5,
                                    color: Color(0xFFC9D3CE),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'Available for your next gig',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: MusikaColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      if (showChips) ...[
        Positioned.fill(
          child: Align(
            alignment: const Alignment(-1.06, -0.28),
            child: const _FloatChip(
              icon: Icons.mail_outline_rounded,
              title: 'New invite',
              subtitle: 'Friday gig for Luna · 2m ago',
            ),
          ),
        ),
        Positioned.fill(
          child: Align(
            alignment: const Alignment(1.04, 0.52),
            child: const _FloatChip(
              icon: Icons.check_circle_outline,
              title: 'You got the gig',
              subtitle: 'Friday Night Acoustic Set · ₱3,500',
            ),
          ),
        ),
      ],
    ],
  );
}

/// One of the little activity chips that hover over the hero artwork.
class _FloatChip extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _FloatChip({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
    decoration: BoxDecoration(
      color: const Color(0xF20E1311),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: MusikaColors.border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x99000000),
          blurRadius: 24,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: MusikaColors.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 13, color: MusikaColors.accent),
        ),
        const SizedBox(width: 9),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                color: MusikaColors.muted,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
