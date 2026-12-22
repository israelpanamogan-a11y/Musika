import 'package:flutter/material.dart';

import '../theme/musika_theme.dart';
import 'decorations.dart';
import 'musika_motion.dart';

/// Inner-page header: eyebrow + large headline, optional trailing action.
/// Mirrors the section headers on the homepage.
class PageHead extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? action;
  final EdgeInsets padding;

  /// Size of the headline. Null uses 44, the size the reference uses on
  /// every inner page.
  final double? titleSize;

  /// The mint waveform that sits beside the headline. On by default, as in
  /// the reference; it is hidden on narrow screens where there is no room.
  final bool wave;

  const PageHead({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.action,
    this.padding = const EdgeInsets.only(bottom: 24),
    this.titleSize,
    this.wave = true,
  });

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.headlineLarge
        ?.copyWith(fontSize: titleSize ?? 44);
    final sub = subtitle == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              subtitle!,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14.5,
                height: 1.5,
                color: MusikaColors.muted,
              ),
            ),
          );

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          RevealFade(
            delay: Duration.zero,
            blur: 4,
            offset: 8,
            child: Eyebrow(eyebrow!),
          ),
          const SizedBox(height: 12),
        ],
        RevealFade(
          delay: const Duration(milliseconds: 70),
          child: Text(title, style: titleStyle),
        ),
        if (sub != null)
          RevealFade(
            delay: const Duration(milliseconds: 140),
            blur: 4,
            offset: 12,
            child: sub,
          ),
      ],
    );

    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, c) {
          final showWave = wave && c.maxWidth >= 700 && action == null;
          final text = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: left),
              if (action != null) ...[
                const SizedBox(width: 20),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: HoverScale(child: action!),
                ),
              ],
            ],
          );
          if (!showWave) return text;
          return Stack(
            children: [
              // Sits behind the headline block, right-aligned, and never
              // widens the layout.
              Positioned(
                right: 0,
                top: 6,
                child: IgnorePointer(
                  child: SoundWave(width: c.maxWidth < 900 ? 150 : 240),
                ),
              ),
              Padding(
                // Leave room for the full waveform plus a gap, so a long
                // headline wraps before it can run into the wave.
                padding: EdgeInsets.only(right: c.maxWidth < 900 ? 170 : 260),
                child: text,
              ),
            ],
          );
        },
      ),
    );
  }
}
