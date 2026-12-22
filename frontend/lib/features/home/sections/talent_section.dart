import 'package:flutter/material.dart';

import '../../../core/api/models.dart';
import '../../../core/theme/musika_theme.dart';
import '../../../core/widgets/musika_motion.dart';
import '../../../core/widgets/musician_card.dart' as cd;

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

/// A musician card: delegates to the shared [cd.MusicianCard] so every
/// musician grid gets the spinning CD and ripple rings.
class MusicianCard extends StatelessWidget {
  final Musician musician;
  final String badge;
  final VoidCallback onTap;

  /// Uses the blue artwork palette instead of the green one.
  final bool blue;

  /// Spin on its own. When false, hovering still starts the motion.
  final bool animate;

  const MusicianCard({
    super.key,
    required this.musician,
    required this.badge,
    required this.onTap,
    this.blue = false,
    this.animate = false,
  });

  @override
  Widget build(BuildContext context) {
    final m = musician;
    final category = m.genres.isNotEmpty ? m.genres.first : 'Musician';

    return TiltOnHover(
      maxTilt: 4,
      child: cd.MusicianCard(
        name: m.name,
        city: m.location,
        category: category,
        statusLabel: badge,
        variant:
            blue ? cd.MusicianCardVariant.blue : cd.MusicianCardVariant.green,
        animate: animate,
        onTap: onTap,
      ),
    );
  }
}
