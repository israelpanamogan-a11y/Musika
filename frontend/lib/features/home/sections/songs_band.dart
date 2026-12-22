import 'package:flutter/material.dart';

import '../../../core/api/models.dart';
import '../../../core/theme/musika_theme.dart';
import '../../../core/widgets/musika_motion.dart';
import '../../songs/song_card.dart';
import 'talent_section.dart';

/// "Fresh from the community" — song/track cards on the dark canvas.
///
/// Audio hosting is a later phase, so these tiles use placeholder artwork
/// while keeping the real artist names and genres.
class SongsBand extends StatelessWidget {
  final List<Musician> artists;
  final VoidCallback onDiscoverAll;
  const SongsBand({
    super.key,
    required this.artists,
    required this.onDiscoverAll,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: MusikaColors.bg,
    padding: const EdgeInsets.fromLTRB(28, 64, 28, 56),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHead(
              eyebrow: 'Fresh from the community',
              title: 'Your next favorite starts here.',
              linkLabel: 'Discover all music',
              onLink: onDiscoverAll,
            ),
            const SizedBox(height: 30),
            LayoutBuilder(
              builder: (context, c) {
                final columns = c.maxWidth > 1000
                    ? 4
                    : (c.maxWidth > 640 ? 2 : 1);
                const gap = 22.0;
                final cardWidth = (c.maxWidth - gap * (columns - 1)) / columns;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: artists.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 22,
                    crossAxisSpacing: gap,
                    // Square artwork + the text block below it.
                    mainAxisExtent: cardWidth + 116,
                  ),
                  itemBuilder: (_, i) => SongCard(
                    artist: artists[i],
                    index: i,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// The vivid mint "free to join" band that closes the page.
class JoinCtaBand extends StatelessWidget {
  final VoidCallback onJoin;
  const JoinCtaBand({super.key, required this.onJoin});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: MusikaColors.accent,
    padding: const EdgeInsets.fromLTRB(28, 40, 28, 40),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: LayoutBuilder(
          builder: (context, c) {
            final copy = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  'FOR THE LOVE OF MAKING MUSIC',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                    color: Color(0xFF06392A),
                  ),
                ),
                SizedBox(height: 14),
                Text(
                  'Free to join. Built for independent artists.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.4,
                    color: MusikaColors.accentInk,
                    height: 1.1,
                  ),
                ),
              ],
            );
            final button = HoverScale(
              child: ElevatedButton.icon(
                onPressed: onJoin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: MusikaColors.mintInk,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                icon: const Icon(Icons.arrow_outward, size: 15),
                label: const Text('Join the community'),
              ),
            );

            if (c.maxWidth > 800) {
              return Row(
                children: [
                  Expanded(child: copy),
                  const SizedBox(width: 30),
                  button,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [copy, const SizedBox(height: 22), button],
            );
          },
        ),
      ),
    ),
  );
}
