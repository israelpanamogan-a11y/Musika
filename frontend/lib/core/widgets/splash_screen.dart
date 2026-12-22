/// Animated app intro shown while the app boots.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/musika_theme.dart';
import 'decorations.dart';
import 'musika_logo.dart';

/// How long the intro stays on screen before fading out.
const Duration kSplashDuration = Duration(milliseconds: 2600);

/// How long the intro takes to fade into the app.
const Duration kSplashFadeDuration = Duration(milliseconds: 450);

/// Sits above the app's navigator and reveals it after the intro.
class SplashOverlay extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const SplashOverlay({
    super.key,
    required this.child,
    this.duration = kSplashDuration,
  });

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay> {
  Timer? _timer;
  bool _visible = true;
  bool _gone = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final total = reduce ? const Duration(milliseconds: 900) : widget.duration;
    _timer = Timer(total, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_gone)
          IgnorePointer(
            ignoring: !_visible,
            child: AnimatedOpacity(
              opacity: _visible ? 1 : 0,
              duration: reduce ? Duration.zero : kSplashFadeDuration,
              curve: Curves.easeOutCubic,
              onEnd: () {
                if (!_visible && mounted) setState(() => _gone = true);
              },
              child: const MusikaSplash(),
            ),
          ),
      ],
    );
  }
}

/// The intro itself: logo pop, animated waveform, tagline and a thin loader.
class MusikaSplash extends StatefulWidget {
  const MusikaSplash({super.key});

  @override
  State<MusikaSplash> createState() => _MusikaSplashState();
}

class _MusikaSplashState extends State<MusikaSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Material(
      color: MusikaColors.bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Soft mint glow behind the logo.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.15),
                radius: 0.95,
                colors: [Color(0x3300E5A0), Color(0x00080A09)],
              ),
            ),
          ),
          Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final t = _controller.value;
                final fade = Curves.easeOutCubic.transform(t);
                final pop = 0.86 + 0.14 * Curves.easeOutBack.transform(t);
                return Opacity(
                  opacity: fade.clamp(0.0, 1.0),
                  child: Transform.scale(scale: pop, child: child),
                );
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const MusikaLogo(height: 52),
                  const SizedBox(height: 20),
                  SoundWave(
                    width: 250,
                    height: 56,
                    bars: 48,
                    color: MusikaColors.accent.withValues(alpha: 0.9),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Find your mix.',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.3,
                      color: MusikaColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Thin loader that fills while the intro is showing.
          Positioned(
            left: 0,
            right: 0,
            bottom: 58,
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 2300),
                curve: Curves.easeInOutCubic,
                builder: (context, value, _) => SizedBox(
                  width: 120,
                  height: 2,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Stack(
                      children: [
                        const Positioned.fill(
                          child: ColoredBox(color: MusikaColors.border),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: value.clamp(0.0, 1.0),
                            heightFactor: 1,
                            child: const ColoredBox(
                              color: MusikaColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
