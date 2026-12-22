/// A reusable musician card: a square gradient tile with a spinning CD and
/// ripple rings, the name, and the city · category line.
///
/// Self-contained: it takes plain strings rather than the app's model, so it
/// can be used anywhere. No packages beyond Flutter are used.
library;

import 'package:flutter/material.dart';

/// The card's sampled design tokens.
class MusicianCardColors {
  static const Color pageBackground = Color(0xFF080A09);
  static const Color accent = Color(0xFF00E5A0);
  static const Color accentDark = Color(0xFF00B883);
  static const Color subtitle = Color(0xFF8B9691);
  static const Color name = Color(0xFFFFFFFF);

  static const List<Color> greenGradientColors = [
    Color(0xFF17382F),
    Color(0xFF11362F),
    Color(0xFF0B231F),
  ];
  static const List<double> greenGradientStops = [0.0, 0.4, 1.0];

  static const List<Color> blueGradientColors = [
    Color(0xFF223049),
    Color(0xFF1D283C),
    Color(0xFF111A2C),
  ];
  static const List<double> blueGradientStops = [0.0, 0.45, 1.0];

  /// White at 7% opacity.
  static const Color cardBorder = Color(0x12FFFFFF);

  static const Color statusPillBackground = Color(0xFF07120E);
  static const Color darkestGreen = Color(0xFF0B231F);
  static const Color darkestBlue = Color(0xFF111A2C);

  static const List<Color> discSweepColors = [
    Color(0xFF101014),
    Color(0xFF34343F),
    Color(0xFF09090C),
    Color(0xFF454554),
    Color(0xFF101014),
    Color(0xFF34343F),
    Color(0xFF09090C),
    Color(0xFF454554),
    Color(0xFF101014),
  ];
}

enum MusicianCardVariant { green, blue }

class MusicianCard extends StatefulWidget {
  final String name;
  final String city;
  final String category;
  final String? statusLabel;
  final MusicianCardVariant variant;

  /// Lets the parent pause the motion (grids, scroll, playing state).
  /// Hovering the card also starts it on web/desktop.
  final bool animate;

  final VoidCallback? onTap;

  const MusicianCard({
    super.key,
    required this.name,
    required this.city,
    required this.category,
    this.statusLabel,
    this.variant = MusicianCardVariant.green,
    this.animate = true,
    this.onTap,
  });

  @override
  State<MusicianCard> createState() => _MusicianCardState();
}

class _MusicianCardState extends State<MusicianCard>
    with TickerProviderStateMixin {
  late final AnimationController _spinController;
  late final AnimationController _rippleController;

  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant MusicianCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) _syncAnimation();
  }

  @override
  void dispose() {
    _spinController.dispose();
    _rippleController.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  /// Only spin and pulse when asked to and when motion is allowed.
  bool get _shouldAnimate => (widget.animate || _hovered) && !_reduceMotion;

  void _syncAnimation() {
    if (_shouldAnimate) {
      if (!_spinController.isAnimating) _spinController.repeat();
      if (!_rippleController.isAnimating) _rippleController.repeat();
    } else {
      _spinController.stop();
      _rippleController.stop();
    }
  }

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
    _syncAnimation();
  }

  List<Color> get _gradientColors => widget.variant == MusicianCardVariant.green
      ? MusicianCardColors.greenGradientColors
      : MusicianCardColors.blueGradientColors;

  List<double> get _gradientStops => widget.variant == MusicianCardVariant.green
      ? MusicianCardColors.greenGradientStops
      : MusicianCardColors.blueGradientStops;

  Color get _darkest => widget.variant == MusicianCardVariant.green
      ? MusicianCardColors.darkestGreen
      : MusicianCardColors.darkestBlue;

  @override
  Widget build(BuildContext context) {
    final card = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: MusicianCardColors.cardBorder),
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 0.75,
                      colors: _gradientColors,
                      stops: _gradientStops,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Rings and CD sit exactly in the middle.
                      Positioned.fill(
                        child: Center(
                          child: RepaintBoundary(
                            child: _CdAndRings(
                              cardWidth: width,
                              spin: _spinController,
                              ripple: _rippleController,
                              animating: _shouldAnimate,
                              darkest: _darkest,
                            ),
                          ),
                        ),
                      ),
                      if (widget.statusLabel != null)
                        Positioned(
                          top: 10,
                          left: 10,
                          child: _StatusPill(label: widget.statusLabel!),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Flexible(
                  child: Text(
                    widget.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: MusicianCardColors.name,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.15,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: MusicianCardColors.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              '${widget.city} · ${widget.category}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: MusicianCardColors.subtitle,
                fontSize: 13,
              ),
            ),
          ],
        );
      },
    );

    return MouseRegion(
      cursor: widget.onTap == null
          ? MouseCursor.defer
          : SystemMouseCursors.click,
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: card,
      ),
    );
  }
}

/// The ripple rings plus the spinning CD, sized from the card width.
class _CdAndRings extends StatelessWidget {
  final double cardWidth;
  final Animation<double> spin;
  final Animation<double> ripple;
  final bool animating;
  final Color darkest;

  const _CdAndRings({
    required this.cardWidth,
    required this.spin,
    required this.ripple,
    required this.animating,
    required this.darkest,
  });

  @override
  Widget build(BuildContext context) {
    final diameter = cardWidth * 0.62;

    return SizedBox(
      width: diameter,
      height: diameter,
      // Clip.none lets the rings grow past the CD; the card clips them.
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          _RippleRings(
            diameter: diameter,
            controller: ripple,
            animating: animating,
          ),
          _Cd(diameter: diameter, spin: spin, darkest: darkest),
        ],
      ),
    );
  }
}

/// Three staggered green rings pulse out from behind the CD.
class _RippleRings extends StatelessWidget {
  final double diameter;
  final Animation<double> controller;
  final bool animating;

  const _RippleRings({
    required this.diameter,
    required this.controller,
    required this.animating,
  });

  @override
  Widget build(BuildContext context) {
    final ring = Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: MusicianCardColors.accent.withValues(alpha: 0.75),
          width: 1.5,
        ),
      ),
    );

    if (!animating) {
      // Faint static rings while paused.
      const scales = [1.0, 1.35, 1.7];
      return Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          for (final scale in scales)
            Transform.scale(
              scale: scale,
              child: Opacity(opacity: 0.2, child: ring),
            ),
        ],
      );
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              _rippleRing(i, ring, controller.value),
          ],
        );
      },
    );
  }

  Widget _rippleRing(int index, Widget ring, double t) {
    // Stagger the three rings by a third of the 3-second cycle.
    final phase = (t + index / 3) % 1.0;
    final eased = Curves.easeOut.transform(phase);
    final scale = 1.0 + 0.9 * eased;
    final opacity = 0.8 * (1.0 - phase);
    return Transform.scale(
      scale: scale,
      child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: ring),
    );
  }
}

/// The CD: a static glow, the rotating disc, and a static rim on top.
class _Cd extends StatelessWidget {
  final double diameter;
  final Animation<double> spin;
  final Color darkest;

  const _Cd({
    required this.diameter,
    required this.spin,
    required this.darkest,
  });

  @override
  Widget build(BuildContext context) {
    final labelSize = diameter * 0.34;
    final holeSize = diameter * 0.14;
    final dotSize = labelSize * 0.09;

    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Static glow — deliberately outside the rotation.
          Container(
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: MusicianCardColors.accent.withValues(alpha: 0.35),
                  blurRadius: diameter * 0.07,
                ),
              ],
            ),
          ),

          // 2. The rotating disc.
          Positioned.fill(
            child: RotationTransition(
              turns: spin,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Black disc with a brushed-metal sweep.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(
                        startAngle: 0,
                        colors: MusicianCardColors.discSweepColors,
                      ),
                    ),
                  ),
                  // Thin groove lines.
                  CustomPaint(
                    painter: GroovePainter(diameter: diameter),
                  ),
                  // Coloured centre label.
                  Center(
                    child: Container(
                      width: labelSize,
                      height: labelSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            MusicianCardColors.accent,
                            MusicianCardColors.accentDark,
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.30),
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
                  // Centre hole in the card's darkest colour.
                  Center(
                    child: Container(
                      width: holeSize,
                      height: holeSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: darkest,
                      ),
                    ),
                  ),
                  // A white dot near the label's top edge makes the spin read.
                  Positioned(
                    left: diameter / 2 - dotSize / 2,
                    top: diameter / 2 - labelSize / 2 + dotSize * 0.8,
                    child: Container(
                      width: dotSize,
                      height: dotSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Static outer rim on top.
          Container(
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.22),
                width: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The small NEW / OPEN TO WORK pill in the card's top-left corner.
class _StatusPill extends StatelessWidget {
  final String label;
  const _StatusPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: MusicianCardColors.statusPillBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: MusicianCardColors.accent.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 4,
            height: 4,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: MusicianCardColors.accent,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: MusicianCardColors.accent,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// Thin concentric grooves for the CD.
class GroovePainter extends CustomPainter {
  final double diameter;

  const GroovePainter({required this.diameter});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxR = size.shortestSide / 2;
    final spacing = diameter * 0.015;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = Colors.black.withValues(alpha: 0.07);

    for (double r = spacing; r < maxR; r += spacing) {
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant GroovePainter oldDelegate) => false;
}
