import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/auth_state.dart';
import '../api/models.dart';
import '../theme/musika_theme.dart';
import 'musika_logo.dart';
import 'musika_widgets.dart';
import '../../features/notifications/notifications.dart';

// Nav press/settle feel. Tune these in one place.
const double pressScale = 0.94;
const double releaseOvershoot = 1.04;
const double settleScale = 0.97;
const Duration pressDuration = Duration(milliseconds: 90);
const Duration releaseDuration = Duration(milliseconds: 180);
const Duration springSettleDuration = Duration(milliseconds: 130);
const Duration navSlideDuration = Duration(milliseconds: 300);
const Duration boxSettleDuration = Duration(milliseconds: 200);
const SpringDescription releaseSpring = SpringDescription(
  mass: 1,
  stiffness: 400,
  damping: 14,
);

/// Site chrome: the persistent header. The routed page below it is passed in
/// as [child], so only the body (and its footer) plays the page transition.
/// Links change with the signed-in role.
class AppShell extends ConsumerWidget {
  final Widget child;

  /// Current path, supplied by the shell route. Inside a shell,
  /// `GoRouterState.of(context)` can report the shell's own state, so the
  /// builder passes the child's path explicitly.
  final String? location;

  const AppShell({super.key, required this.child, this.location});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authProvider);
    final user = authAsync.valueOrNull?.user;
    // The path only (no query) so /musicians?genre=pop still counts as the
    // Musicians tab.
    final loc = location ?? GoRouterState.of(context).uri.path;

    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 900;
    final tiny = width < 480;

    final navItems = user == null
        ? const <_NavItem>[
            _NavItem('Hire musicians', '/musicians'),
            _NavItem('Find gigs', '/gigs'),
            _NavItem('Discover music', '/songs'),
            _NavItem('Pricing', '/pricing'),
          ]
        : user.role == 'admin'
            ? const <_NavItem>[
                _NavItem('Admin', '/admin'),
                _NavItem('Payments', '/admin/payments'),
                _NavItem('Users', '/admin/users'),
                _NavItem('Pricing', '/pricing'),
              ]
            : <_NavItem>[
            const _NavItem('Find gigs', '/gigs'),
            const _NavItem('Musicians', '/musicians'),
            const _NavItem('Dashboard', '/dashboard'),
            if (user.role == 'recruiter')
              const _NavItem('Recruitment', '/recruitment'),
            if (user.role == 'client' || user.role == 'musician')
              const _NavItem('Placements', '/recruitment'),
            if (user.role == 'musician')
              const _NavItem('My applications', '/applications/mine'),
            if (user.role == 'client')
              const _NavItem('My gigs', '/gigs/mine'),
            if (user.role == 'recruiter')
              const _NavItem('Bulk search', '/bulk-search'),
            const _NavItem('My profile', '/profile/me'),
            if (user.role == 'musician' || user.role == 'recruiter')
              const _NavItem('Invites', '/invites/mine'),
            const _NavItem('Pricing', '/pricing'),
          ];
    final canPost = user?.role == 'client';

    return Scaffold(
      backgroundColor: MusikaColors.bg,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Color(0xF20A0D0C),
              border: Border(
                bottom: BorderSide(color: MusikaColors.borderSoft),
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: tiny ? 14 : 28,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.go('/'),
                        child: const MusikaLogo(height: 21),
                      ),
                      SizedBox(width: tiny ? 12 : 34),
                      if (!compact)
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: _SlidingNav(
                              items: navItems,
                              currentLocation: loc,
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                      if (user == null) ...[
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            onTap: () => context.go('/login'),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: tiny ? 8 : 14,
                                vertical: 8,
                              ),
                              child: const Text(
                                'Log in',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13.5,
                                  color: MusikaColors.text,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: tiny ? 4 : 8),
                        ElevatedButton(
                          onPressed: () => context.go('/signup'),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                              horizontal: tiny ? 14 : 20,
                              vertical: 12,
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: Text(tiny ? 'Join' : 'Join Musika'),
                        ),
                      ] else ...[
                        if (canPost) ...[
                          ElevatedButton(
                            onPressed: () => context.go('/gigs/new'),
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: tiny ? 16 : 22,
                                vertical: 12,
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            child: Text(tiny ? 'Post' : 'Post gig'),
                          ),
                          SizedBox(width: tiny ? 8 : 14),
                        ],
                        if (user.role != 'admin') ...[
                          const _AttentionBell(),
                          const SizedBox(width: 10),
                        ],
                        _UserMenu(user: user, compact: compact, tiny: tiny),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// The routed page below the persistent header.
///
/// It owns the scroll view and the footer, so the body and footer fade/slide
/// together during a route change, while the header stays completely still.
/// Every route gets a fresh instance, which means each page starts at the top.
class PageBody extends StatelessWidget {
  final Widget child;
  const PageBody({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MusikaColors.bg,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [child, const SiteFooter()],
        ),
      ),
    );
  }
}

/// One destination in the top navigation.
class _NavItem {
  final String label;
  final String path;
  const _NavItem(this.label, this.path);
}

/// The shared green underline that slides between nav items.
///
/// Every item is measured with a [GlobalKey], and the single [AnimatedPositioned]
/// underline moves to the active item's text. The active item is derived from
/// the current go_router location, so refresh, back/forward, and links outside
/// the navbar all agree. Routes that are not one of the tabs hide the
/// underline.
class _SlidingNav extends StatefulWidget {
  final List<_NavItem> items;
  final String currentLocation;

  const _SlidingNav({required this.items, required this.currentLocation});

  @override
  State<_SlidingNav> createState() => _SlidingNavState();
}

class _SlidingNavState extends State<_SlidingNav>
    with TickerProviderStateMixin {
  final _stackKey = GlobalKey();
  final Map<String, GlobalKey> _itemKeys = {};

  _Indicator? _indicator;
  double? _lastViewportWidth;
  bool _measureScheduled = false;
  String? _lastMeasuredPath;

  /// A silent clock matching the slide, used to start the box settle when the
  /// box actually arrives. The shared AnimatedPositioned itself is unchanged.
  late final AnimationController _boxSlideClock;
  late final AnimationController _boxSettleController;

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  GlobalKey _keyFor(String path) =>
      _itemKeys.putIfAbsent(path, () => GlobalKey());

  /// The tab that owns the current location, or null when the location is
  /// not one of the navbar destinations (home, gig detail, songs, etc.).
  String? get _activePath {
    for (final item in widget.items) {
      if (item.path == widget.currentLocation) return item.path;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _boxSlideClock = AnimationController(
      vsync: this,
      duration: navSlideDuration,
    )..addStatusListener(_onBoxSlideStatus);
    _boxSettleController = AnimationController(
      vsync: this,
      duration: boxSettleDuration,
    )..value = 1.0;
    // The first paint has no slide, so it should not settle either.
    _lastMeasuredPath = _activePath;
    _scheduleMeasure();
  }

  /// The box has just arrived, so play its small 0.97 -> 1.0 settle.
  void _onBoxSlideStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_reduceMotion) {
      _boxSettleController.forward(from: 0);
    }
  }

  void _startBoxSettleSequence() {
    _boxSettleController.stop();
    _boxSettleController.value = 1.0;
    if (_reduceMotion) return;
    _boxSlideClock.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant _SlidingNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    final itemsChanged =
        oldWidget.items.length != widget.items.length ||
        oldWidget.items.any(
          (item) => !widget.items.any((next) => next.path == item.path),
        );
    if (itemsChanged || oldWidget.currentLocation != widget.currentLocation) {
      _scheduleMeasure();
    }
  }

  @override
  void dispose() {
    _boxSlideClock
      ..removeStatusListener(_onBoxSlideStatus)
      ..dispose();
    _boxSettleController.dispose();
    super.dispose();
  }

  /// Measure after the frame so every text has its final width.
  void _scheduleMeasure() {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (mounted) _measure();
    });
  }

  void _measure() {
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final activePath = _activePath;
    if (stackBox == null) return;

    if (activePath == null) {
      _lastMeasuredPath = null;
      _boxSlideClock.stop();
      _boxSettleController.value = 1.0;
      if (_indicator != null) setState(() => _indicator = null);
      return;
    }

    final itemBox =
        _itemKeys[activePath]?.currentContext?.findRenderObject() as RenderBox?;
    if (itemBox == null) return;

    // The measured item box already includes the 14 x 8 padding around the
    // text, so the soft background can use it exactly. Positions are relative
    // to the nav strip, so horizontal scrolling keeps the box with its label.
    final offset = itemBox.localToGlobal(Offset.zero, ancestor: stackBox);
    final next = _Indicator(
      offset.dx,
      offset.dy,
      itemBox.size.width,
      itemBox.size.height,
    );

    // Start the box clock on the same frame its target changes, so the small
    // settle begins when the slide finishes rather than on the first paint.
    if (activePath != _lastMeasuredPath) {
      _lastMeasuredPath = activePath;
      _startBoxSettleSequence();
    }

    if (_indicator == null ||
        _indicator!.left != next.left ||
        _indicator!.top != next.top ||
        _indicator!.width != next.width ||
        _indicator!.height != next.height) {
      setState(() => _indicator = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final duration = reduceMotion ? Duration.zero : navSlideDuration;
    final activePath = _activePath;

    // Re-measure when the window changes size; the text widths and offsets
    // can both move.
    final viewportWidth = MediaQuery.sizeOf(context).width;
    if (_lastViewportWidth != viewportWidth) {
      _lastViewportWidth = viewportWidth;
      _scheduleMeasure();
    }

    return Stack(
      key: _stackKey,
      clipBehavior: Clip.none,
      children: [
        // Painted first, so the soft box sits behind the labels and can never
        // cover their text.
        if (activePath != null && _indicator != null)
          AnimatedPositioned(
            duration: duration,
            curve: Curves.easeInOutCubic,
            left: _indicator!.left,
            top: _indicator!.top,
            width: _indicator!.width,
            height: _indicator!.height,
            child: AnimatedBuilder(
              animation: _boxSettleController,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: MusikaColors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              // Only the box's paint scale settles; its measured left/width
              // are untouched.
              builder: (context, child) {
                final value = reduceMotion ? 1.0 : _boxSettleController.value;
                final t = Curves.easeOutCubic.transform(value);
                final scale = settleScale + (1 - settleScale) * t;
                return Transform.scale(scale: scale, child: child);
              },
            ),
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in widget.items)
              _SlidingNavItem(
                key: _keyFor(item.path),
                label: item.label,
                active: item.path == activePath,
                onTap: () => context.go(item.path),
              ),
          ],
        ),
      ],
    );
  }
}

class _Indicator {
  final double left;
  final double top;
  final double width;
  final double height;
  const _Indicator(this.left, this.top, this.width, this.height);
}

/// A single nav link. Hover only lightens the text; the shared soft box is
/// drawn behind the active item by [_SlidingNav].
class _SlidingNavItem extends StatefulWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SlidingNavItem({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  State<_SlidingNavItem> createState() => _SlidingNavItemState();
}

class _SlidingNavItemState extends State<_SlidingNavItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;

  bool _pressed = false;
  bool _hover = false;
  bool _focused = false;

  /// True while the release spring is travelling to [releaseOvershoot].
  bool _springPhase = false;

  /// Set when the pointer leaves during a press, so the click is ignored.
  bool _ignoreTap = false;

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(vsync: this, duration: pressDuration)
      ..value = 1.0;
    _pressController.addStatusListener(_onPressStatus);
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

  @override
  void dispose() {
    _pressController
      ..removeStatusListener(_onPressStatus)
      ..dispose();
    super.dispose();
  }

  void _pressDown(TapDownDetails _) {
    _ignoreTap = false;
    setState(() => _pressed = true);
    if (_reduceMotion) return;
    _springPhase = false;
    _pressController.animateTo(
      pressScale,
      duration: pressDuration,
      curve: Curves.easeOut,
    );
  }

  void _release({required bool cancelled}) {
    if (!_pressed) return;
    setState(() => _pressed = false);

    if (_reduceMotion) {
      _springPhase = false;
      _pressController.value = 1.0;
      return;
    }

    if (cancelled) {
      // A cancelled press returns cleanly, with no overshoot.
      _springPhase = false;
      _pressController.animateTo(
        1.0,
        duration: releaseDuration,
        curve: Curves.easeOutCubic,
      );
      return;
    }

    // Every nav tap is a selection, so it gets the springy release.
    _springPhase = true;
    _pressController.animateWith(
      SpringSimulation(
        releaseSpring,
        _pressController.value,
        releaseOvershoot,
        0,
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
    final base = widget.active
        ? MusikaColors.accent
        : (_hover ? MusikaColors.text : MusikaColors.muted);
    // A press brightens the label immediately, then eases back.
    final color = _pressed
        ? Color.lerp(base, Colors.white, 0.18)!
        : base;
    final textDuration = reduce
        ? const Duration(milliseconds: 120)
        : (_pressed ? pressDuration : navSlideDuration);

    final item = AnimatedContainer(
      duration: reduce
          ? const Duration(milliseconds: 120)
          : const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      // The shared box is measured from this padded box, so its edges sit
      // 14 px beside and 8 px above/below the label.
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        // A clear ring outside the item; it does not affect layout.
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: MusikaColors.accent.withValues(alpha: 0.70),
                  blurRadius: 0,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: AnimatedDefaultTextStyle(
        duration: textDuration,
        curve: Curves.easeInOutCubic,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 13.5,
          fontWeight: widget.active ? FontWeight.w600 : FontWeight.w400,
          color: color,
          height: 1.2,
        ),
        child: Text(widget.label),
      ),
    );

    final scaled = AnimatedBuilder(
      animation: _pressController,
      child: item,
      builder: (context, child) => Transform.scale(
        scale: _reduceMotion ? 1.0 : _pressController.value,
        child: child,
      ),
    );

    return Semantics(
      selected: widget.active,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => _hoverChanged(true),
        onExit: _pointerExit,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: _tap,
            onTapDown: _pressDown,
            onTapUp: _tapUp,
            onTapCancel: _tapCancel,
            onFocusChange: (value) => setState(() => _focused = value),
            customBorder: const StadiumBorder(),
            splashFactory: NoSplash.splashFactory,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: scaled,
          ),
        ),
      ),
    );
  }
}

/// The bell in the header. Shows how many things are waiting on the user, and
/// opens the notification panel when clicked.
class _AttentionBell extends ConsumerWidget {
  const _AttentionBell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(attentionProvider);
    final read = ref.watch(notificationsReadProvider);
    final count = read ? 0 : (a?.total ?? 0);
    final items = ref.watch(notificationsProvider);

    return MenuAnchor(
      alignmentOffset: const Offset(-230, 14),
      style: const MenuStyle(
        backgroundColor: WidgetStatePropertyAll(MusikaColors.panel),
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
        elevation: WidgetStatePropertyAll(0),
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            side: BorderSide(color: MusikaColors.border),
          ),
        ),
      ),
      menuChildren: [
        NotificationPanel(
          items: items,
          waiting: count,
          emptyMessage: items.isEmpty
              ? 'Nothing is waiting on you right now.'
              : 'Nothing new right now.',
          onOpen: (n) => context.go(n.route),
          onMarkAllRead: () =>
              ref.read(notificationsReadProvider.notifier).state = true,
        ),
      ],
      builder: (context, controller, child) {
        return Tooltip(
          message: count == 0
              ? 'Nothing waiting on you'
              : '$count item${count == 1 ? '' : 's'} waiting on you',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () {
                // Refresh when the panel is opened, so it is never stale.
                if (!controller.isOpen) {
                  ref.invalidate(dashboardProvider);
                }
                controller.isOpen ? controller.close() : controller.open();
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: MusikaColors.border),
                      color: MusikaColors.panel,
                    ),
                    child: const Icon(
                      Icons.notifications_none,
                      size: 17,
                      color: MusikaColors.muted,
                    ),
                  ),
                  if (count > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: MusikaColors.accent,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: MusikaColors.bg,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          count > 9 ? '9+' : '$count',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: MusikaColors.accentInk,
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
    );
  }
}

/// Avatar + name + chevron, opening a menu of account and role links.
class _UserMenu extends ConsumerWidget {
  final MusikaUser user;
  final bool compact;
  final bool tiny;
  const _UserMenu({
    required this.user,
    required this.compact,
    required this.tiny,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      color: MusikaColors.panel,
      tooltip: 'Account menu',
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: MusikaColors.border),
      ),
      offset: const Offset(0, 44),
      onSelected: (v) async {
        if (v == '__logout') {
          await ref.read(authProvider.notifier).logout();
          if (context.mounted) context.go('/');
          return;
        }
        context.go(v);
      },
      itemBuilder: (_) => [
        if (compact) ...[
          if (user.role == 'admin') ...[
            const PopupMenuItem(value: '/admin', child: Text('Admin overview')),
            const PopupMenuItem(
              value: '/admin/payments',
              child: Text('Payments'),
            ),
            const PopupMenuItem(value: '/admin/users', child: Text('Users')),
            const PopupMenuItem(
              value: '/admin/monetization',
              child: Text('Monetization'),
            ),
            const PopupMenuItem(value: '/admin/audit', child: Text('Audit log')),
            const PopupMenuItem(value: '/pricing', child: Text('Pricing')),
          ] else ...[
            const PopupMenuItem(value: '/gigs', child: Text('Find gigs')),
            const PopupMenuItem(value: '/musicians', child: Text('Musicians')),
            const PopupMenuItem(value: '/dashboard', child: Text('Dashboard')),
            if (user.role == 'recruiter')
              const PopupMenuItem(
                value: '/recruitment',
                child: Text('Recruitment'),
              ),
            if (user.role == 'client' || user.role == 'musician')
              const PopupMenuItem(
                value: '/recruitment',
                child: Text('Placements'),
              ),
            if (user.role == 'musician')
              const PopupMenuItem(
                value: '/applications/mine',
                child: Text('My applications'),
              ),
            if (user.role == 'client')
              const PopupMenuItem(value: '/gigs/mine', child: Text('My gigs')),
            if (user.role == 'recruiter')
              const PopupMenuItem(
                value: '/bulk-search',
                child: Text('Bulk talent search'),
              ),
            const PopupMenuItem(value: '/profile/me', child: Text('My profile')),
            if (user.role == 'musician' || user.role == 'recruiter')
              const PopupMenuItem(value: '/invites/mine', child: Text('Invites')),
            if (user.role == 'client')
              const PopupMenuItem(value: '/gigs/new', child: Text('Post gig')),
            const PopupMenuItem(value: '/pricing', child: Text('Pricing')),
          ],
          const PopupMenuDivider(),
        ],
        const PopupMenuItem(value: '__logout', child: Text('Log out')),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          UserAvatar(
            photoUrl: user.photoUrl,
            name: user.name,
            radius: 15,
            background: MusikaColors.accentSoft,
            foreground: MusikaColors.accent,
          ),
          if (!tiny) ...[
            const SizedBox(width: 9),
            Text(
              user.name,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
          const SizedBox(width: 4),
          const Icon(Icons.expand_more, size: 17, color: MusikaColors.muted),
        ],
      ),
    );
  }
}

/// Dark footer with the wordmark, link columns, and a bottom bar.
class SiteFooter extends ConsumerWidget {
  const SiteFooter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only a client/venue posts standard gigs. Musicians get applications;
    // recruiters get their placement and bulk-search tools.
    final role = ref.watch(authProvider).valueOrNull?.user?.role;
    final explore = <(String, String)>[
      if (role == 'admin') ...[
        ('Admin overview', '/admin'),
        ('Payments', '/admin/payments'),
        ('Users', '/admin/users'),
        ('Monetization', '/admin/monetization'),
        ('Audit log', '/admin/audit'),
        ('Pricing', '/pricing'),
      ] else ...[
        ('Hire musicians', '/musicians'),
        ('Find gigs', '/gigs'),
        ('Discover music', '/songs'),
        ('Pricing', '/pricing'),
        if (role == 'musician') ...[
          ('Placements', '/recruitment'),
          ('My applications', '/applications/mine'),
        ] else if (role == 'recruiter') ...[
          ('Recruitment', '/recruitment'),
          ('Bulk talent search', '/bulk-search'),
          ('Invites', '/invites/mine'),
        ] else ...[
          ('Placements', '/recruitment'),
          ('Post a gig', '/gigs/new'),
        ],
      ],
    ];

    Widget col(String title, List<(String, String)> links) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: MusikaColors.muted2,
          ),
        ),
        const SizedBox(height: 14),
        ...links.map(
          (l) => Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: GestureDetector(
              onTap: () => context.go(l.$2),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Text(
                  l.$1,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    color: MusikaColors.muted,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      color: const Color(0xFF060807),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 48, 28, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth > 820;
                    final brand = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const MusikaLogo(height: 20),
                        const SizedBox(height: 14),
                        const SizedBox(
                          width: 240,
                          child: Text(
                            'A home for people who make music.\nAnd the people who hire them.',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              color: MusikaColors.muted,
                              height: 1.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            _Social(
                              icon: Icons.camera_alt_outlined,
                              onTap: () {},
                            ),
                            const SizedBox(width: 9),
                            _Social(icon: Icons.alternate_email, onTap: () {}),
                            const SizedBox(width: 9),
                            _Social(
                              icon: Icons.music_note_outlined,
                              onTap: () {},
                            ),
                          ],
                        ),
                      ],
                    );
                    final columns = Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: col('Explore', explore)),
                        const SizedBox(width: 24),
                        Expanded(
                          child: col('For musicians', [
                            ('Create your profile', '/signup'),
                            ('Publish a song', '/songs'),
                            ('Artist resources', '/musicians'),
                            ('Community guidelines', '/'),
                          ]),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: col('Musika', [
                            ('Our story', '/'),
                            ('How it works', '/'),
                            ('Help & support', '/'),
                            ('Get in touch', '/'),
                          ]),
                        ),
                      ],
                    );
                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 2, child: brand),
                          const SizedBox(width: 40),
                          Expanded(flex: 3, child: columns),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [brand, const SizedBox(height: 28), columns],
                    );
                  },
                ),
                const SizedBox(height: 34),
                const Divider(color: MusikaColors.borderSoft),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, c) {
                    final left = Text(
                      '© 2026 Musika. All sounds welcome.',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: MusikaColors.muted2,
                      ),
                    );
                    final right = Wrap(
                      spacing: 18,
                      runSpacing: 6,
                      children: [
                        _FootLink('Privacy policy', '/'),
                        _FootLink('Terms of service', '/'),
                        _FootLink('English / PHP', '/'),
                      ],
                    );
                    if (c.maxWidth > 720) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [left, right],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [left, const SizedBox(height: 12), right],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Social extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _Social({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: MusikaColors.border),
        ),
        child: Icon(icon, size: 15, color: MusikaColors.muted),
      ),
    ),
  );
}

class _FootLink extends StatelessWidget {
  final String label;
  final String path;
  const _FootLink(this.label, this.path);

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => context.go(path),
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          color: MusikaColors.muted2,
        ),
      ),
    ),
  );
}
