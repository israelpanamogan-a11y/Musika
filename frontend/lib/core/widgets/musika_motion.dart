/// Shared motion effects inspired by the reference motion study.
///
/// These are deliberately limited to compositor-friendly opacity and
/// transform changes, and they all respect the OS reduce-motion setting.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

// Reveal
const Duration revealDuration = Duration(milliseconds: 520);
const double revealOffset = 18;
const double revealBlur = 8;

// 3D hover tilt
const Duration tiltDuration = Duration(milliseconds: 180);
const double tiltMaxDegrees = 5;
const double tiltHoverScale = 1.01;

// Button hover
const Duration hoverScaleDuration = Duration(milliseconds: 180);
const double hoverScaleAmount = 1.03;

/// Fades, lifts and softly blurs its child into place once.
///
/// Use a small [delay] to sequence a heading, subtitle and action without
/// rebuilding the rest of the screen.
class RevealFade extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offset;
  final double blur;

  const RevealFade({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = revealDuration,
    this.offset = revealOffset,
    this.blur = revealBlur,
  });

  @override
  State<RevealFade> createState() => _RevealFadeState();
}

class _RevealFadeState extends State<RevealFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    final total = widget.delay + widget.duration;
    _controller = AnimationController(vsync: this, duration: total);
    final start = total.inMicroseconds == 0
        ? 0.0
        : widget.delay.inMicroseconds / total.inMicroseconds;
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _animation,
      child: widget.child,
      builder: (context, child) {
        final t = _animation.value;
        final lifted = Transform.translate(
          offset: Offset(0, widget.offset * (1 - t)),
          child: child,
        );
        final faded = Opacity(opacity: t, child: lifted);
        if (t >= 0.995 || widget.blur <= 0) return faded;
        return ImageFiltered(
          imageFilter: ImageFilter.blur(
            sigmaX: widget.blur * (1 - t),
            sigmaY: widget.blur * (1 - t),
          ),
          child: faded,
        );
      },
    );
  }
}

/// Tilts artwork toward the pointer, like the album in the motion study.
class TiltOnHover extends StatefulWidget {
  final Widget child;
  final double maxTilt;
  final double hoverScale;

  const TiltOnHover({
    super.key,
    required this.child,
    this.maxTilt = tiltMaxDegrees,
    this.hoverScale = tiltHoverScale,
  });

  @override
  State<TiltOnHover> createState() => _TiltOnHoverState();
}

class _TiltOnHoverState extends State<TiltOnHover> {
  Offset _tilt = Offset.zero;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return widget.child;
    }
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final height = c.maxHeight;
        return MouseRegion(
          onHover: (event) {
            if (width <= 0 || height <= 0) return;
            final dx = (event.localPosition.dx / width - 0.5).clamp(-0.5, 0.5);
            final dy = (event.localPosition.dy / height - 0.5).clamp(-0.5, 0.5);
            setState(() {
              _hover = true;
              _tilt = Offset(-dy * 2 * widget.maxTilt, dx * 2 * widget.maxTilt);
            });
          },
          onExit: (_) => setState(() {
            _hover = false;
            _tilt = Offset.zero;
          }),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween<Offset>(begin: Offset.zero, end: _tilt),
            duration: tiltDuration,
            curve: Curves.easeOutCubic,
            child: RepaintBoundary(child: widget.child),
            builder: (context, tilt, child) {
              final matrix = Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateX(tilt.dx * math.pi / 180)
                ..rotateY(tilt.dy * math.pi / 180);
              if (_hover) {
                matrix.scaleByDouble(
                  widget.hoverScale,
                  widget.hoverScale,
                  1.0,
                  1.0,
                );
              }
              return Transform(
                alignment: Alignment.center,
                transform: matrix,
                child: child,
              );
            },
          ),
        );
      },
    );
  }
}

/// Scales a button or link gently on hover. Layout is never affected.
class HoverScale extends StatefulWidget {
  final Widget child;
  final double scale;

  const HoverScale({
    super.key,
    required this.child,
    this.scale = hoverScaleAmount,
  });

  @override
  State<HoverScale> createState() => _HoverScaleState();
}

class _HoverScaleState extends State<HoverScale> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return widget.child;
    }
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _hover ? widget.scale : 1.0,
        duration: hoverScaleDuration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
