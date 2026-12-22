import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/musika_theme.dart';
import '../../../core/widgets/decorations.dart';
import '../../../core/widgets/musika_logo.dart';

/// Split-screen layout shared by every authentication page: the pitch on the
/// left over a mint glow and a waveform floor, the form card on the right.
class AuthSplit extends StatelessWidget {
  final Widget card;

  /// The small mint eyebrow above the headline ("Welcome back").
  final String eyebrow;

  /// The oversized headline. Defaults to the pitch the signed-out pages share.
  final String? headline;
  final String? description;

  const AuthSplit({
    super.key,
    required this.card,
    required this.eyebrow,
    this.headline,
    this.description,
  });

  static const _copy =
      'Real opportunities. Clear budgets. No playing for "exposure".';

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final head = headline ?? 'Find gigs and get booked.';
    final desc = description ?? _copy;

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 980) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(
                  height: 210,
                  child: _AuthArtPanel(compact: true),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 26,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Eyebrow(eyebrow),
                          const SizedBox(height: 16),
                          Text(
                            head,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.2,
                              height: 1.06,
                              color: MusikaColors.text,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            desc,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14.5,
                              height: 1.6,
                              color: MusikaColors.muted,
                            ),
                          ),
                          const SizedBox(height: 24),
                          card,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final height = math.max(760.0, math.min(980.0, size.height - 64));

        return SizedBox(
          height: height,
          child: DecoratedBox(
            // One full-width wash behind both halves, so the left artwork and
            // the form side share the same gradient instead of meeting at a
            // hard vertical seam.
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0x5C0E5A3F), Color(0x00080A09)],
                stops: [0.0, 0.75],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 53,
                  child: _AuthArtPanel(
                    paintGradient: false,
                    eyebrow: eyebrow,
                    headline: head,
                    description: desc,
                  ),
                ),
                Expanded(
                  flex: 47,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 24,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: card,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The green auth artwork: a subtle top gradient, the copy, a large white
/// waveform, the wordmark in the bottom-left and the page dots bottom-right.
class _AuthArtPanel extends StatelessWidget {
  final bool compact;
  final bool paintGradient;
  final String? eyebrow;
  final String headline;
  final String description;

  const _AuthArtPanel({
    this.compact = false,
    this.paintGradient = true,
    this.eyebrow,
    this.headline = '',
    this.description = '',
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final height = c.maxHeight;
        final side = compact ? 18.0 : 48.0;
        final waveHeight = compact ? 72.0 : math.min(170.0, height * 0.24);
        final waveTop = compact ? 42.0 : height * 0.17;

        return DecoratedBox(
          decoration: paintGradient
              ? const BoxDecoration(
                  // A little green at the top, fading into the page canvas.
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x5C0E5A3F), Color(0x00080A09)],
                    stops: [0.0, 0.55],
                  ),
                )
              : const BoxDecoration(),
          child: Stack(
            children: [
              // ---- the copy (desktop only; compact shows it under the art) --
              if (!compact) ...[
                Positioned(
                  left: side,
                  top: 54,
                  child: Eyebrow(eyebrow ?? 'Welcome back'),
                ),
                Positioned(
                  left: side,
                  right: side,
                  top: height * 0.46,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          headline,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 50,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -2.0,
                            height: 1.04,
                            color: MusikaColors.text,
                          ),
                        ),
                        const SizedBox(height: 20),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Text(
                            description,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              height: 1.6,
                              color: MusikaColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              // ---- the large white waveform --------------------------------
              Positioned(
                left: side,
                right: side,
                top: waveTop,
                height: waveHeight,
                child: SoundWave(
                  width: width - side * 2,
                  height: waveHeight,
                  bars: compact ? 48 : 96,
                  color: Colors.white.withValues(alpha: 0.82),
                ),
              ),
              Positioned(
                left: side,
                bottom: compact ? 18 : 36,
                child: const MusikaLogo(height: 26, color: Colors.white),
              ),
              Positioned(
                right: side,
                bottom: compact ? 22 : 40,
                child: const _PageDots(),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The five little page dots in the bottom-right of the artwork.
class _PageDots extends StatelessWidget {
  const _PageDots();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 5; i++) ...[
        if (i > 0) const SizedBox(width: 9),
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: i == 2 ? 0.55 : 0.28),
          ),
        ),
      ],
    ],
  );
}

/// The dark form card used by the auth pages.
class AuthCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? footer;

  /// An inline link that closes the subtitle line ("New to Musika? Join
  /// Musika"), as the reference draws it.
  final String? subtitleLink;
  final String? subtitleLinkTarget;

  const AuthCard({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.footer,
    this.subtitleLink,
    this.subtitleLinkTarget,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(28, 30, 28, 28),
    decoration: BoxDecoration(
      color: const Color(0xFF111614),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF1F2724)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x66000000),
          blurRadius: 40,
          offset: Offset(0, 18),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 30,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.1,
            height: 1.1,
            color: MusikaColors.text,
          ),
        ),
        if (subtitle != null || subtitleLink != null) ...[
          const SizedBox(height: 12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    height: 1.5,
                    color: MusikaColors.muted,
                  ),
                ),
              if (subtitleLink != null && subtitleLinkTarget != null)
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => context.go(subtitleLinkTarget!),
                    child: Text(
                      subtitleLink!,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: MusikaColors.accent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        ...children,
        if (footer != null) ...[const SizedBox(height: 18), footer!],
      ],
    ),
  );
}

/// A form field with its label sitting above the input.
class AuthField extends StatelessWidget {
  final String label;
  final Widget child;
  const AuthField({super.key, required this.label, required this.child});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: MusikaColors.muted,
        ),
      ),
      const SizedBox(height: 8),
      child,
    ],
  );
}

/// Inline error message shown inside the card.
class AuthError extends StatelessWidget {
  final String message;
  const AuthError({super.key, required this.message});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0x22E5484D),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0x66E5484D)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline, size: 16, color: Color(0xFFFF9296)),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              height: 1.45,
              color: Color(0xFFFF9296),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The mint confirmation box used on the reset pages.
class AuthNotice extends StatelessWidget {
  final String title;
  final String? detail;
  final IconData icon;
  const AuthNotice({
    super.key,
    required this.title,
    this.detail,
    this.icon = Icons.check_circle_outline,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
    decoration: BoxDecoration(
      color: const Color(0x1400E5A0),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0x4D00E5A0)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: MusikaColors.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: MusikaColors.accent,
                ),
              ),
              if (detail != null) ...[
                const SizedBox(height: 3),
                Text(
                  detail!,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    height: 1.45,
                    color: MusikaColors.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

/// "New to Musika? Join Musika" style footer link.
class AuthFooterLink extends StatelessWidget {
  final String prompt;
  final String action;
  final String target;
  const AuthFooterLink({
    super.key,
    required this.prompt,
    required this.action,
    required this.target,
  });

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    children: [
      Text(
        prompt,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          color: MusikaColors.muted,
        ),
      ),
      MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => context.go(target),
          child: Text(
            action,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: MusikaColors.accent,
            ),
          ),
        ),
      ),
    ],
  );
}

/// Full-width mint submit button used on the auth pages.
class AuthSubmit extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  final Key? buttonKey;
  final bool outlined;
  const AuthSubmit({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.buttonKey,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = busy
        ? const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: MusikaColors.accentInk,
            ),
          )
        : Text(label);

    if (outlined) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          key: buttonKey,
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: child,
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: accentGlow(opacity: 0.30, blur: 30),
      ),
      child: ElevatedButton(
        key: buttonKey,
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Password field with a show/hide toggle.
class AuthPasswordField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Key? fieldKey;
  final String? hint;

  const AuthPasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.textInputAction,
    this.onSubmitted,
    this.fieldKey,
    this.hint,
  });

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) => AuthField(
    label: widget.label,
    child: TextField(
      key: widget.fieldKey,
      controller: widget.controller,
      obscureText: _obscured,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        color: MusikaColors.text,
      ),
      decoration: InputDecoration(
        hintText: widget.hint,
        suffixIcon: IconButton(
          onPressed: () => setState(() => _obscured = !_obscured),
          icon: Icon(
            _obscured
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 17,
            color: MusikaColors.muted2,
          ),
          tooltip: _obscured ? 'Show password' : 'Hide password',
        ),
      ),
    ),
  );
}
