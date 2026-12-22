/// A filter tab: the label, the count, and whether it is the active one.
///
/// Used by the screens that narrow a list by status - My applications,
/// Invites, Discover music, My gigs and the gig board. The selected look is a
/// solid green chip with no visible outline, and every pill presses and
/// springs on its own.
library;

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/musika_theme.dart';

// Feel constants. Tune these in one place.
const double pressScale = 0.94;
const double releaseOvershoot = 1.04;
const double releaseKick = 2.0;
const Duration pressDuration = Duration(milliseconds: 90);
const Duration releaseDuration = Duration(milliseconds: 180);
const Duration springSettleDuration = Duration(milliseconds: 130);
/// Time for the solid green fill to sweep across the pill on press.
const Duration fillCoverDuration = Duration(milliseconds: 260);

/// Time for the fill to settle once the tap lands as a selection.
const Duration selectDuration = Duration(milliseconds: 300);
const Duration deselectDuration = Duration(milliseconds: 180);
const Duration glowDuration = Duration(milliseconds: 400);

/// The one-shot bloom that plays when a pill becomes selected.
const double glowOpacity = 0.30;
const double glowBlur = 16;

/// Green ink ripple clipped to the pill shape.
const double rippleOpacity = 0.18;

/// The pill keeps its layout size, so wrapped rows never reflow.
const double tabHorizontalPadding = 20;
const double tabTopPadding = 12;
const double tabBottomPadding = 10;

/// Fully rounded, as in the solid-fill reference.
const double tabRadius = 999;

const SpringDescription releaseSpring = SpringDescription(
  mass: 1,
  stiffness: 400,
  damping: 14,
);

class FilterPill extends StatefulWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const FilterPill({
    super.key,
    required this.label,
    this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  State<FilterPill> createState() => _FilterPillState();
}

class _FilterPillState extends State<FilterPill>
    with TickerProviderStateMixin {
  late final AnimationController _selectController;
  late final AnimationController _pressController;
  late final AnimationController _glowController;

  /// Drives the solid fill while the finger is down, before the tap lands.
  late final AnimationController _fillController;

  bool _pressed = false;
  bool _hover = false;
  bool _focused = false;

  /// True while the pill is losing its selection, so the green fill fades
  /// instead of sweeping back across the label.
  bool _deselecting = false;

  /// Where the finger went down; the solid fill grows from this point.
  Offset? _fillOrigin;

  /// True while the release spring is travelling to [releaseOvershoot].
  bool _springPhase = false;

  /// Set when the pointer leaves during a press, so the click is ignored.
  bool _ignoreTap = false;

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  @override
  void initState() {
    super.initState();
    _selectController = AnimationController(
      vsync: this,
      duration: selectDuration,
      value: widget.selected ? 1 : 0,
    );
    _pressController = AnimationController(vsync: this, duration: pressDuration)
      ..value = 1.0;
    _pressController.addStatusListener(_onPressStatus);
    _glowController = AnimationController(vsync: this, duration: glowDuration);
    _fillController = AnimationController(
      vsync: this,
      duration: fillCoverDuration,
    );
  }

  @override
  void didUpdateWidget(covariant FilterPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected) return;

    _deselecting = !widget.selected;

    if (_reduceMotion) {
      _selectController.value = widget.selected ? 1 : 0;
      _fillController.value = widget.selected ? 1 : 0;
      _glowController.value = 0;
    } else if (widget.selected) {
      // Selected: the solid fill sweeps across, then the one-shot bloom.
      _selectController.animateTo(
        1,
        duration: selectDuration,
        curve: Curves.easeOutCubic,
      );
      _glowController.forward(from: 0);
    } else {
      // Deselected: quicker, no glow and no bounce.
      _selectController.animateTo(
        0,
        duration: deselectDuration,
        curve: Curves.easeOutCubic,
      );
      _fillController.animateTo(
        0,
        duration: deselectDuration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _selectController.dispose();
    _glowController.dispose();
    _fillController.dispose();
    _pressController
      ..removeStatusListener(_onPressStatus)
      ..dispose();
    super.dispose();
  }

  /// The spring lands just above 1.0; a short ease settles it back.
  void _onPressStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _springPhase) {
      _springPhase = false;
      _pressController.animateTo(
        1.0,
        duration: springSettleDuration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _pressDown(TapDownDetails details) {
    _ignoreTap = false;
    _deselecting = false;
    // The fill grows from the exact tap point.
    _fillOrigin = details.localPosition;
    setState(() => _pressed = true);
    if (_reduceMotion) {
      _fillController.value = 1;
      return;
    }
    _springPhase = false;
    _pressController.animateTo(
      pressScale,
      duration: pressDuration,
      curve: Curves.easeOut,
    );
    // Start covering with the solid colour while the finger is down.
    _fillController.animateTo(
      1,
      duration: fillCoverDuration,
      curve: Curves.easeOut,
    );
  }

  void _release({required bool cancelled}) {
    if (!_pressed) return;
    setState(() => _pressed = false);

    if (_reduceMotion) {
      _springPhase = false;
      _pressController.value = 1.0;
      if (cancelled) _fillController.value = 0;
      return;
    }

    if (cancelled) {
      // A cancelled press returns cleanly, with no overshoot, and the fill
      // slides back off.
      _springPhase = false;
      _pressController.animateTo(
        1.0,
        duration: releaseDuration,
        curve: Curves.easeOutCubic,
      );
      _fillController.animateTo(
        0,
        duration: releaseDuration,
        curve: Curves.easeOutCubic,
      );
      return;
    }

    _springPhase = true;
    _pressController.animateWith(
      SpringSimulation(
        releaseSpring,
        _pressController.value,
        releaseOvershoot,
        releaseKick,
      ),
    );
  }

  void _tapUp(TapUpDetails _) => _release(cancelled: false);
  void _tapCancel() => _release(cancelled: true);

  void _hoverChanged(bool hovering) {
    if (_hover != hovering) setState(() => _hover = hovering);
  }

  void _pointerExit(PointerExitEvent _) {
    _hoverChanged(false);
    if (_pressed) {
      // The pointer left while held: undo the press and suppress the click.
      _ignoreTap = true;
      _release(cancelled: true);
    }
  }

  void _tap() {
    if (_ignoreTap) {
      _ignoreTap = false;
      return;
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion;

    return Semantics(
      selected: widget.selected,
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => _hoverChanged(true),
        onExit: _pointerExit,
        child: AnimatedBuilder(
          // Rebuild only this pill while it presses, selects or blooms.
          animation: Listenable.merge([
            _pressController,
            _selectController,
            _glowController,
            _fillController,
          ]),
          builder: (context, _) {
            final selectedT = _selectController.value.clamp(0.0, 1.0);
            // The solid cover follows either the press preview or the final
            // selection, whichever is further along.
            final t = math.max(
              selectedT,
              _fillController.value.clamp(0.0, 1.0),
            );

            // The base chip stays neutral; the solid green cover sweeps over it.
            final neutralFill = _pressed
                ? Color.alphaBlend(
                    Colors.black.withValues(alpha: 0.12),
                    MusikaColors.panel,
                  )
                : MusikaColors.panel;

            final neutralBorder = _hover
                ? MusikaColors.muted2
                : MusikaColors.border;
            // At full selection the border matches the green fill, so there is
            // no visible outline.
            var border = Color.lerp(neutralBorder, MusikaColors.accent, t)!;
            if (_pressed) {
              border = Color.alphaBlend(
                Colors.black.withValues(alpha: 0.15),
                border,
              );
            }

            // Press darkens the green cover too.
            final coverColor = _pressed
                ? Color.alphaBlend(
                    Colors.black.withValues(alpha: 0.12),
                    MusikaColors.accent,
                  )
                : MusikaColors.accent;

            // Dark ink on the green chip, grey when neutral.
            final labelColor = Color.lerp(
              _hover ? MusikaColors.text : MusikaColors.muted,
              MusikaColors.accentInk,
              t,
            )!;
            final countColor = Color.lerp(
              MusikaColors.muted,
              MusikaColors.accentInk,
              t,
            )!;

            // One soft bloom as it becomes selected; sin gives grow-and-fade.
            final glow = reduce
                ? 0.0
                : math.sin(math.pi * _glowController.value).clamp(0.0, 1.0);
            final scale = reduce ? 1.0 : _pressController.value;

            return Transform.scale(
              scale: scale,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: _tap,
                  onTapDown: _pressDown,
                  onTapUp: _tapUp,
                  onTapCancel: _tapCancel,
                  onFocusChange: (value) => setState(() => _focused = value),
                  customBorder: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tabRadius),
                  ),
                  splashFactory: reduce
                      ? NoSplash.splashFactory
                      : InkRipple.splashFactory,
                  splashColor: MusikaColors.accent.withValues(
                    alpha: rippleOpacity,
                  ),
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  child: Stack(
                    children: [
                      // Chip behind the label: fill, border and bloom.
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: neutralFill,
                            borderRadius: BorderRadius.circular(tabRadius),
                            border: Border.all(color: border),
                            boxShadow: glow > 0.001
                                ? [
                                    BoxShadow(
                                      color: MusikaColors.accent.withValues(
                                        alpha: glowOpacity * glow,
                                      ),
                                      blurRadius: glowBlur * glow,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      ),
                      // The solid green cover. It grows from the tap point
                      // while pressed and fades out when deselected.
                      if (t > 0)
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(tabRadius),
                            child: CustomPaint(
                              painter: _RadialFillPainter(
                                origin: _fillOrigin,
                                progress: _deselecting ? 1.0 : t,
                                opacity: _deselecting ? t : 1.0,
                                color: coverColor,
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        // Same padding as before, so the pill never reflows.
                        padding: const EdgeInsets.fromLTRB(
                          tabHorizontalPadding,
                          tabTopPadding,
                          tabHorizontalPadding,
                          tabBottomPadding,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.label,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: labelColor,
                              ),
                            ),
                            // The reference only prints a count once there is
                            // something to count.
                            if (widget.count != null && widget.count! > 0) ...[
                              const SizedBox(width: 7),
                              Text(
                                '${widget.count}',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: countColor,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      // Keyboard focus ring, drawn on top and size-neutral.
                      if (_focused)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(tabRadius),
                                border: Border.all(
                                  color: MusikaColors.accent,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Paints the solid green cover as a circle growing from the tap point.
///
/// The circle is clipped to the pill by the caller's [ClipRRect].
class _RadialFillPainter extends CustomPainter {
  final Offset? origin;
  final double progress;
  final double opacity;
  final Color color;

  const _RadialFillPainter({
    required this.origin,
    required this.progress,
    required this.opacity,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = origin ?? size.center(Offset.zero);
    final corners = <Offset>[
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];
    final maxRadius = corners
        .map((corner) => (corner - center).distance)
        .reduce(math.max);
    final radius = maxRadius * progress.clamp(0.0, 1.0);
    if (radius <= 0 || opacity <= 0) return;

    canvas.drawCircle(
      center,
      radius,
      Paint()..color = color.withValues(alpha: opacity.clamp(0.0, 1.0)),
    );
  }

  @override
  bool shouldRepaint(covariant _RadialFillPainter old) =>
      old.origin != origin ||
      old.progress != progress ||
      old.opacity != opacity ||
      old.color != color;
}
