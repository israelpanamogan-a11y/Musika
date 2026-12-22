import 'package:flutter/material.dart';

import '../api/dio_client.dart';
import '../theme/musika_theme.dart';
import '../utils/format.dart';

/// A user's photo, or their initials when they have not uploaded one.
///
/// The initials are always painted underneath, so the avatar never looks
/// empty while the photo loads — and if the photo fails to load, the
/// initials are simply left showing.
class UserAvatar extends StatelessWidget {
  final String? photoUrl;
  final String name;
  final double radius;
  final Color? background;

  /// Colour of the initials. Defaults to the ink colour that reads on the
  /// accent background.
  final Color? foreground;

  /// Overrides the initials. Normally they come from the name; a screen that
  /// shows something that is not a name (a gig title, say) can pass its own.
  final String? initials;

  /// Draws the thin mint ring (with a gap) used on the dashboard.
  final bool ring;

  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = 22,
    this.background,
    this.foreground,
    this.initials,
    this.ring = false,
  });

  String get _initials {
    final override = initials;
    if (override != null && override.isNotEmpty) return override;
    return initialsOf(name);
  }

  @override
  Widget build(BuildContext context) {
    final resolved = resolvePhotoUrl(photoUrl);
    final bg = background ?? MusikaColors.accent;
    final diameter = radius * 2;

    final avatar = SizedBox(
      width: diameter,
      height: diameter,
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: bg,
              child: Center(
                child: Text(
                  _initials,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: radius * 0.72,
                    fontWeight: FontWeight.w700,
                    color: foreground ?? MusikaColors.accentInk,
                  ),
                ),
              ),
            ),
            if (resolved != null)
              Image.network(
                resolved,
                fit: BoxFit.cover,
                // A photo that fails to load must not take the page down —
                // the initials are shown instead.
                errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );

    if (!ring) return avatar;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: MusikaColors.accent.withValues(alpha: 0.55)),
      ),
      child: avatar,
    );
  }
}

/// One standard loading spinner, reused everywhere.
class LoadingView extends StatelessWidget {
  final String label;
  const LoadingView({super.key, this.label = 'Loading…'});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: MusikaColors.accent),
            ),
            const SizedBox(height: 14),
            Text(label, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: MusikaColors.muted)),
          ]),
        ),
      );
}

/// One error message with retry, reused everywhere.
class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const ErrorView({super.key, required this.message, this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, color: MusikaColors.red, size: 30),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: MusikaColors.text)),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ]),
        ),
      );
}

/// One empty-state widget, reused everywhere.
class EmptyView extends StatelessWidget {
  final String title;
  final String hint;
  final Widget? action;
  const EmptyView({super.key, required this.title, required this.hint, this.action});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.inbox_outlined, color: MusikaColors.muted2, size: 32),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600, color: MusikaColors.text)),
            const SizedBox(height: 6),
            Text(hint, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: MusikaColors.muted)),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
}

/// Status chip (open/booked/completed/…).
///
/// A soft tinted rounded rectangle with a thin border and the status in
/// ordinary sentence case, which is how the reference designs show it.
class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip({super.key, required this.status});
  @override
  Widget build(BuildContext context) {
    Color fg;
    Color bg;
    switch (status.toLowerCase()) {
      case 'open':
      case 'accepted':
        fg = const Color(0xFF5CF0BC);
        bg = const Color(0x1F00E5A0);
        break;
      case 'sent':
      case 'completed':
        fg = const Color(0xFF9DBFFB);
        bg = const Color(0x224F83F1);
        break;
      case 'booked':
      case 'pending':
        fg = const Color(0xFFF6C453);
        bg = const Color(0x22F5A524);
        break;
      case 'rejected':
      case 'declined':
      case 'cancelled':
      case 'expired':
        fg = const Color(0xFFFF9296);
        bg = const Color(0x22E5484D);
        break;
      default:
        fg = MusikaColors.muted;
        bg = MusikaColors.panel;
    }
    final label = switch (status.toLowerCase()) {
      'open' => 'Open',
      'accepted' => 'Accepted',
      'rejected' => 'Rejected',
      'declined' => 'Declined',
      'cancelled' => 'Cancelled',
      'expired' => 'Expired',
      'booked' => 'Booked',
      'completed' => 'Completed',
      'pending' => 'Pending',
      'sent' => 'Sent',
      'withdrawn' => 'Withdrawn',
      _ => status,
    };
    // The reference shows status as a small uppercase pill with a leading
    // dot, so the state reads at a glance next to a title.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.40)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              height: 1.1,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.55,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Responsive helpers.
bool isPhone(BuildContext context) => MediaQuery.sizeOf(context).width < 640;

/// A tablet-width screen: two columns rather than one or three.
bool isTablet(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  return width >= 640 && width < 1000;
}

/// Previous / Next pager. Wraps instead of overflowing on a phone.
class Pagination extends StatelessWidget {
  final int offset;
  final int limit;
  final int total;
  final String unit;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const Pagination({
    super.key,
    required this.offset,
    required this.limit,
    required this.total,
    required this.unit,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final page = offset ~/ limit + 1;
    final pages = ((total + limit - 1) ~/ limit).clamp(1, 999);
    final label = Text(
      'Page $page of $pages • $total $unit',
      textAlign: TextAlign.center,
      style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: MusikaColors.muted),
    );
    final prev = OutlinedButton(onPressed: offset == 0 ? null : onPrevious, child: const Text('← Previous'));
    final next = OutlinedButton(onPressed: offset + limit >= total ? null : onNext, child: const Text('Next →'));

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 460) {
          return Column(children: [
            prev,
            const SizedBox(height: 8),
            label,
            const SizedBox(height: 8),
            next,
          ]);
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [prev, const SizedBox(width: 12), label, const SizedBox(width: 12), next],
        );
      },
    );
  }
}

/// Dropdown that matches the bordered filter fields (no default underline).
class FilterDropdown<T> extends StatelessWidget {
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  const FilterDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: MusikaColors.bgSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: MusikaColors.border),
        ),
        // The item must be allowed to shrink, otherwise a long option overflows.
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            items: items,
            onChanged: onChanged,
            isExpanded: true,
            isDense: true,
            dropdownColor: MusikaColors.panel,
            borderRadius: BorderRadius.circular(12),
            icon: const Icon(Icons.expand_more, size: 18, color: MusikaColors.muted),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              color: MusikaColors.text,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      );
}

/// A destructive action — Cancel gig, Reject, Withdraw — as the reference
/// draws it: a quiet red-tinted pill that stays secondary to the mint CTA.
class DangerButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Key? buttonKey;

  const DangerButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.buttonKey,
  });

  @override
  Widget build(BuildContext context) => OutlinedButton(
        key: buttonKey,
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFFF9296),
          backgroundColor: const Color(0x1FE5484D),
          side: const BorderSide(color: Color(0x66E5484D)),
        ),
        child: Text(label),
      );
}

/// A card that rises a few pixels on hover, and presses down on click.
///
/// Wraps whatever the card already is, so it does not change layout and does
/// not fight with the card's own tap handler (it listens to pointer events
/// without entering the gesture arena).
class HoverLift extends StatefulWidget {
  final Widget child;

  /// How far the card rises on hover, in logical pixels.
  final double lift;

  const HoverLift({super.key, required this.child, this.lift = 3});

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    // -1 while pressed (card sinks), +1 while hovered (card rises).
    final position = (_hover ? 1.0 : 0.0) - (_down ? 1.0 : 0.0);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (_) => setState(() => _down = true),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: position),
          duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, -widget.lift * t),
            child: child,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

Widget pagePadding({required Widget child, double maxWidth = 820}) => Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36), child: child),
      ),
    );
