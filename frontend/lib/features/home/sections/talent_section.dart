import 'package:flutter/material.dart';

import '../../../core/api/models.dart';
import '../../../core/theme/musika_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/musika_motion.dart';
import '../../../core/widgets/musika_widgets.dart';
import '../widgets/art_tile.dart';

/// Section shell used by the dark bands: eyebrow + headline + optional link
/// or action pill on the right.
class SectionHead extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? linkLabel;
  final VoidCallback? onLink;

  /// A pill button in place of the text link (the talent section's
  /// "Explore all musicians").
  final Widget? action;

  final Color titleColor;
  final Color eyebrowColor;
  final EdgeInsets padding;

  const SectionHead({
    super.key,
    required this.eyebrow,
    required this.title,
    this.linkLabel,
    this.onLink,
    this.action,
    this.titleColor = MusikaColors.text,
    this.eyebrowColor = MusikaColors.accent,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final link = linkLabel == null
        ? null
        : MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: onLink,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    linkLabel!,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: eyebrowColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 6),
                  ArrowOut(color: eyebrowColor, size: 13),
                ],
              ),
            ),
          );

    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, c) {
          final head = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RevealFade(
                blur: 3,
                offset: 8,
                child: Eyebrow(eyebrow, color: eyebrowColor),
              ),
              const SizedBox(height: 14),
              RevealFade(
                delay: const Duration(milliseconds: 70),
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.2,
                    color: titleColor,
                    height: 1.12,
                  ),
                ),
              ),
            ],
          );
          final trailing = action ?? link;

          if (c.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                head,
                if (trailing != null) ...[const SizedBox(height: 16), trailing],
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: head),
              if (trailing != null) ...[const SizedBox(width: 20), trailing],
            ],
          );
        },
      ),
    );
  }
}

/// A musician card, matching the reference: artwork with their initials, a
/// badge, then the name and the trade line.
class MusicianCard extends StatelessWidget {
  final Musician musician;
  final String badge;
  final VoidCallback onTap;
  const MusicianCard({
    super.key,
    required this.musician,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final m = musician;
    final trade = [
      if (m.location.isNotEmpty) m.location,
      if (m.genres.isNotEmpty) m.genres.first,
    ].join(' · ');

    final card = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TiltOnHover(
              maxTilt: 4,
              child: AspectRatio(
                aspectRatio: 1.06,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ArtTile(
                        variant: m.name.length,
                        radius: BorderRadius.circular(14),
                        rings: true,
                      ),
                    ),
                    Positioned.fill(
                      child: Center(
                        child: Text(
                          initialsOf(m.name),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 58,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -2,
                            color: Color(0x3DFFFFFF),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC08120E),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: MusikaColors.accent.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 4,
                              height: 4,
                              decoration: const BoxDecoration(
                                color: MusikaColors.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              badge.toUpperCase(),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: MusikaColors.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Flexible(
                  child: Text(
                    m.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: MusikaColors.text,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                if (m.available) ...[
                  const SizedBox(width: 6),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: MusikaColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              trade,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: MusikaColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
    return HoverLift(child: card);
  }
}
