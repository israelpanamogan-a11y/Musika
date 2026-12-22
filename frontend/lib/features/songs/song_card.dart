/// The song card used on the homepage's music strip and the "Discover music"
/// page, so the two always look the same.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/widgets/decorations.dart';
import '../../core/widgets/musika_motion.dart';
import '../../core/widgets/musika_widgets.dart';
import '../home/widgets/art_tile.dart';

/// One track: the artwork, a play button, the genre, the title and the artist.
class SongCard extends StatelessWidget {
  final Musician artist;
  final int index;

  /// Show the track length next to the genre.
  final bool showDuration;

  /// Height of the artwork. Null makes it a square (the width it is given).
  final double? artworkHeight;

  const SongCard({
    super.key,
    required this.artist,
    required this.index,
    this.showDuration = false,
    this.artworkHeight,
  });

  static const _genres = ['INDIE / FOLK', 'POP', 'ELECTRONIC', 'PUNK / SOUL'];
  static const _durations = ['3:42', '4:08', '5:16', '3:56'];
  static const _titles = [
    'After the rain',
    'Soft focus',
    'Out of orbit',
    'Sunday kind of love',
  ];

  /// The artwork, with the vinyl grooves, the waveform floor and the play
  /// button the reference centres on every track.
  Widget _artwork() {
    final stack = LayoutBuilder(
      builder: (context, c) => Stack(
        fit: StackFit.expand,
        children: [
          ArtTile(
            variant: index + 1,
            radius: BorderRadius.circular(12),
            rings: true,
          ),
          // Centre the 56 px button on the same point as the painted grooves.
          Positioned(
            left: c.maxWidth / 2 - 28,
            top: c.maxHeight * kArtRingCenterY - 28,
            child: Container(
              width: 56,
              height: 56,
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
          // Centred waveform across the bottom of the artwork.
          Positioned(
            left: c.maxWidth * 0.10,
            right: c.maxWidth * 0.10,
            bottom: 14,
            child: SoundWave(
              width: c.maxWidth * 0.80,
              height: 40,
              bars: 52,
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
        ],
      ),
    );

    final height = artworkHeight;
    final artwork = height == null
        ? AspectRatio(aspectRatio: 1, child: stack)
        : SizedBox(height: height, child: stack);
    return TiltOnHover(maxTilt: 4, child: artwork);
  }

  @override
  Widget build(BuildContext context) {
    final genre = _genres[index % _genres.length];
    final title = _titles[index % _titles.length];
    final duration = _durations[index % _durations.length];

    final card = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.go('/musicians/${artist.id}'),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: MusikaColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MusikaColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- the artwork ---------------------------------------------
              _artwork(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      genre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: MusikaColors.accent,
                      ),
                    ),
                  ),
                  if (showDuration) ...[
                    const Spacer(),
                    Text(
                      duration,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        color: MusikaColors.muted2,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 7),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.35,
                  color: MusikaColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                artist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  color: MusikaColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return HoverLift(child: card);
  }
}
