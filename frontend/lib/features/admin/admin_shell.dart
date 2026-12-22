import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api/admin.dart';
import '../../core/api/auth_state.dart';
import '../../core/widgets/musika_logo.dart';
import '../../core/widgets/musika_widgets.dart';
import 'admin_colors.dart';
import 'admin_theme.dart';

class _AdminNavItem {
  final String label;
  final String path;
  final IconData icon;
  const _AdminNavItem(this.label, this.path, this.icon);
}

const _primaryNav = <_AdminNavItem>[
  _AdminNavItem('Overview', '/admin', Icons.space_dashboard_outlined),
  _AdminNavItem('Payments', '/admin/payments', Icons.receipt_long_outlined),
  _AdminNavItem('Users', '/admin/users', Icons.people_alt_outlined),
  _AdminNavItem('Recruitment', '/admin/recruitment', Icons.badge_outlined),
];

const _secondaryNav = <_AdminNavItem>[
  _AdminNavItem('Monetization', '/admin/monetization', Icons.tune_outlined),
  _AdminNavItem('Audit log', '/admin/audit', Icons.history_outlined),
];

bool _active(String location, String path) {
  if (path == '/admin') return location == '/admin';
  return location == path || location.startsWith('$path/');
}

/// Dedicated admin chrome: sidebar on desktop, bottom bar plus a More sheet on
/// mobile. Admin routes are mounted outside the public AppShell, so the admin
/// gets a work-tool frame instead of the marketplace header.
class AdminShell extends ConsumerWidget {
  final Widget child;
  final String? location;

  const AdminShell({super.key, required this.child, this.location});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider).valueOrNull;
    final user = auth?.user;
    final loc = location ?? GoRouterState.of(context).uri.path;
    final attention = ref.watch(adminOverviewProvider).valueOrNull?.attention;
    final wide = MediaQuery.sizeOf(context).width >= 980;

    final badges = <String, int>{
      '/admin/payments': attention?.pendingPayments ?? 0,
      '/admin/users': attention?.suspendedUsers ?? 0,
      '/admin/recruitment': attention?.placementDisputes ?? 0,
    };

    Future<void> signOut() async {
      await ref.read(authProvider.notifier).logout();
      if (context.mounted) context.go('/login');
    }

    final dark = ref.watch(adminDarkProvider);
    AdminColors.light = !dark;

    final page = Scaffold(
      backgroundColor: AdminColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              userName: user?.name ?? 'Admin',
              userEmail: user?.email ?? '',
              dark: dark,
              onToggleTheme: () => ref.read(adminDarkProvider.notifier).toggle(),
              onSignOut: signOut,
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (wide)
                    _Sidebar(
                      loc: loc,
                      badges: badges,
                      userName: user?.name ?? 'Admin',
                      userEmail: user?.email ?? '',
                      onSignOut: signOut,
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      key: const PageStorageKey<String>('admin-page-scroll'),
                      padding: EdgeInsets.zero,
                      child: child,
                    ),
                  ),
                ],
              ),
            ),
            if (!wide)
              _BottomBar(
                loc: loc,
                badges: badges,
                moreActive:
                    _secondaryNav.any((item) => _active(loc, item.path)),
                onMore: () => _showMore(context, loc, signOut),
              ),
          ],
        ),
      ),
    );

    // The theme swap is masked by a short fade from the canvas colour, so the
    // frame changes softly without remounting the page (filters, unsaved
    // controls and scroll position all survive the switch).
    return Theme(
      data: adminTheme(dark),
      child: _ThemeFade(dark: dark, child: page),
    );
  }

  void _showMore(BuildContext context, String loc, Future<void> Function() signOut) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AdminColors.panel,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in _secondaryNav)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    item.icon,
                    color: _active(loc, item.path)
                        ? AdminColors.accent
                        : AdminColors.muted,
                  ),
                  title: Text(
                    item.label,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      color: _active(loc, item.path)
                          ? AdminColors.accent
                          : AdminColors.text,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    context.go(item.path);
                  },
                ),
              Divider(color: AdminColors.border, height: 22),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.storefront_outlined, color: AdminColors.muted),
                title: Text(
                  'View marketplace',
                  style: TextStyle(fontFamily: 'Inter', color: AdminColors.text),
                ),
                onTap: () {
                  Navigator.pop(context);
                  context.go('/');
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.logout, color: AdminColors.red),
                title: Text(
                  'Sign out',
                  style: TextStyle(fontFamily: 'Inter', color: AdminColors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  signOut();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Briefly veils the admin frame with the new canvas colour whenever the mode
/// changes. The child keeps its element (and state) across the switch.
class _ThemeFade extends StatefulWidget {
  final bool dark;
  final Widget child;

  const _ThemeFade({required this.dark, required this.child});

  @override
  State<_ThemeFade> createState() => _ThemeFadeState();
}

class _ThemeFadeState extends State<_ThemeFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 0,
  );
  late final Animation<double> _opacity = Tween<double>(begin: 0, end: 1)
      .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void didUpdateWidget(covariant _ThemeFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dark == widget.dark) return;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _controller.value = 0;
    } else {
      _controller.reverse(from: 1);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        IgnorePointer(
          child: FadeTransition(
            key: const ValueKey<String>('admin-theme-fade'),
            opacity: _opacity,
            child: ColoredBox(color: AdminColors.bg),
          ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  final String userName;
  final String userEmail;
  final bool dark;
  final VoidCallback onToggleTheme;
  final Future<void> Function() onSignOut;

  const _TopBar({
    required this.userName,
    required this.userEmail,
    required this.dark,
    required this.onToggleTheme,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 700;
    final tiny = width < 430;
    return Container(
      height: 58,
      padding: EdgeInsets.symmetric(horizontal: narrow ? 14 : 22),
      decoration: BoxDecoration(
        color: AdminColors.topBar,
        border: Border(bottom: BorderSide(color: AdminColors.borderSoft)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.go('/admin'),
            child: MusikaLogo(height: 19, color: AdminColors.text),
          ),
          SizedBox(width: 12),
          if (!tiny)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AdminColors.accentSoft,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AdminColors.accent.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                'ADMIN',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: AdminColors.accent,
                ),
              ),
            ),
          if (!narrow) ...[
            SizedBox(width: 18),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 520),
                  child: SizedBox(
                    height: 36,
                    child: TextField(
                      onSubmitted: (value) {
                        final text = value.trim();
                        if (text.isEmpty) return;
                        final looksLikeReference =
                            RegExp(r'[0-9]').hasMatch(text) &&
                            (text.toUpperCase().startsWith('GC') ||
                                text.length >= 8);
                        context.go(
                          '${looksLikeReference ? '/admin/payments' : '/admin/users'}?q=${Uri.encodeComponent(text)}',
                        );
                      },
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search users, payments, references',
                        hintStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          color: AdminColors.muted2,
                        ),
                        prefixIcon: Icon(Icons.search, size: 17),
                        suffixIcon: Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              '/',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                color: AdminColors.muted2,
                              ),
                            ),
                          ),
                        ),
                        filled: true,
                        fillColor: AdminColors.panel,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9),
                          borderSide: BorderSide(color: AdminColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9),
                          borderSide: BorderSide(color: AdminColors.border),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 16),
          ] else
            Spacer(),
          if (!narrow) ...[
            _AdminClock(),
            SizedBox(width: 14),
            Container(width: 1, height: 20, color: AdminColors.borderSoft),
            SizedBox(width: 14),
            Text(
              userEmail,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: AdminColors.muted,
              ),
            ),
            SizedBox(width: 10),
          ] else ...[
            Flexible(
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _AdminClock(compact: true),
                ),
              ),
            ),
            SizedBox(width: 8),
          ],
          _ThemeToggle(dark: dark, onPressed: onToggleTheme),
          SizedBox(width: 2),
          UserAvatar(
            name: userName,
            radius: 15,
            background: AdminColors.accentSoft,
            foreground: AdminColors.accent,
          ),
          SizedBox(width: 6),
          IconButton(
            tooltip: 'Sign out',
            onPressed: onSignOut,
            icon: Icon(Icons.logout, size: 17, color: AdminColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ThemeToggle extends StatelessWidget {
  final bool dark;
  final VoidCallback onPressed;

  const _ThemeToggle({required this.dark, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Tooltip(
      message: dark ? 'Switch to light mode' : 'Switch to dark mode',
      child: InkResponse(
        onTap: onPressed,
        radius: 22,
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AdminColors.panel,
            border: Border.all(color: AdminColors.border),
          ),
          child: AnimatedSwitcher(
            duration: reduce ? Duration.zero : Duration(milliseconds: 320),
            transitionBuilder: (child, animation) {
              final rotate = Tween<double>(begin: 0.6, end: 1).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              );
              return RotationTransition(
                turns: rotate,
                child: FadeTransition(opacity: animation, child: child),
              );
            },
            child: Icon(
              dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              key: ValueKey<bool>(dark),
              size: 16,
              color: dark ? AdminColors.amber : AdminColors.accent,
            ),
          ),
        ),
      ),
    );
  }
}

/// Live local time in the admin top bar. Updates once a minute and stays quiet
/// when the OS asks for reduced motion.
class _AdminClock extends StatefulWidget {
  final bool compact;

  const _AdminClock({this.compact = false});

  @override
  State<_AdminClock> createState() => _AdminClockState();
}

class _AdminClockState extends State<_AdminClock> {
  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(Duration(seconds: 15), (_) {
      final now = DateTime.now();
      if (now.minute == _now.minute && now.day == _now.day) return;
      if (mounted) setState(() => _now = now);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = _now;
    final base = TextStyle(
      fontFamily: 'Inter',
      fontSize: widget.compact ? 10.5 : 11.5,
      color: AdminColors.muted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final time = Text(
      DateFormat('h:mm a').format(now),
      style: base.copyWith(
        color: AdminColors.text,
        fontWeight: FontWeight.w600,
        fontVariations: const [FontVariation('wght', 600)],
      ),
    );
    if (widget.compact) return time;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.schedule, size: 13, color: AdminColors.muted2),
        SizedBox(width: 6),
        Text(DateFormat('EEE d MMM').format(now), style: base),
        SizedBox(width: 6),
        Container(
          width: 3,
          height: 3,
          decoration: BoxDecoration(
            color: AdminColors.muted2,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 6),
        time,
      ],
    );
  }
}

class _Sidebar extends StatelessWidget {
  final String loc;
  final Map<String, int> badges;
  final String userName;
  final String userEmail;
  final Future<void> Function() onSignOut;

  const _Sidebar({
    required this.loc,
    required this.badges,
    required this.userName,
    required this.userEmail,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 226,
      decoration: BoxDecoration(
        color: AdminColors.panel,
        border: Border(right: BorderSide(color: AdminColors.borderSoft)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SidebarNav(loc: loc, badges: badges),
          Spacer(),
          Divider(color: AdminColors.borderSoft, height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                UserAvatar(
                  name: userName,
                  radius: 16,
                  background: AdminColors.accentSoft,
                  foreground: AdminColors.accent,
                ),
                SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        userEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          color: AdminColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: onSignOut,
                  icon: Icon(Icons.logout, size: 16, color: AdminColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const Duration _navSlideDuration = Duration(milliseconds: 300);
const double _sectionHeight = 48;
const double _businessSectionHeight = 44;
const double _itemHeight = 40;

/// Sidebar links with one soft mint highlight that slides between sections,
/// matching the top navigation used by the other roles.
class _SidebarNav extends StatelessWidget {
  final String loc;
  final Map<String, int> badges;

  const _SidebarNav({required this.loc, required this.badges});

  int? get _activeIndex {
    for (var i = 0; i < _primaryNav.length; i++) {
      if (_active(loc, _primaryNav[i].path)) return i;
    }
    for (var i = 0; i < _secondaryNav.length; i++) {
      if (_active(loc, _secondaryNav[i].path)) {
        return _primaryNav.length + i;
      }
    }
    return null;
  }

  double _topFor(int index) {
    if (index < _primaryNav.length) {
      return _sectionHeight + index * _itemHeight;
    }
    return _sectionHeight +
        _primaryNav.length * _itemHeight +
        _businessSectionHeight +
        (index - _primaryNav.length) * _itemHeight;
  }

  @override
  Widget build(BuildContext context) {
    final index = _activeIndex;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final children = <Widget>[
      _SectionLabel(
        'OPERATIONS',
        height: _sectionHeight,
        topPadding: 18,
      ),
      for (final item in _primaryNav)
        _SidebarLink(
          item: item,
          active: _active(loc, item.path),
          badge: badges[item.path] ?? 0,
        ),
      _SectionLabel(
        'BUSINESS',
        height: _businessSectionHeight,
        topPadding: 14,
      ),
      for (final item in _secondaryNav)
        _SidebarLink(
          item: item,
          active: _active(loc, item.path),
          badge: 0,
        ),
    ];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (index != null)
          AnimatedPositioned(
            duration: reduce ? Duration.zero : _navSlideDuration,
            curve: Curves.easeInOutCubic,
            left: 10,
            top: _topFor(index),
            width: 206,
            height: _itemHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AdminColors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final double height;
  final double topPadding;

  const _SectionLabel(
    this.text, {
    required this.height,
    this.topPadding = 0,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, topPadding, 18, 0),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: AdminColors.muted2,
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarLink extends StatelessWidget {
  final _AdminNavItem item;
  final bool active;
  final int badge;

  const _SidebarLink({required this.item, required this.active, required this.badge});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _itemHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => context.go(item.path),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Icon(
                    item.icon,
                    size: 17,
                    color: active ? AdminColors.accent : AdminColors.muted,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.label,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                        color: active ? AdminColors.accent : AdminColors.text,
                      ),
                    ),
                  ),
                  if (badge > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AdminColors.amber.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AdminColors.amber.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        '$badge',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.amber,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final String loc;
  final Map<String, int> badges;
  final bool moreActive;
  final VoidCallback onMore;

  const _BottomBar({
    required this.loc,
    required this.badges,
    required this.moreActive,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    final items = <(_AdminNavItem, int)>[
      (_primaryNav[0], 0),
      (_primaryNav[1], badges['/admin/payments'] ?? 0),
      (_primaryNav[2], badges['/admin/users'] ?? 0),
      (_primaryNav[3], badges['/admin/recruitment'] ?? 0),
    ];
    var activeIndex = -1;
    for (var i = 0; i < items.length; i++) {
      if (_active(loc, items[i].$1.path)) {
        activeIndex = i;
        break;
      }
    }
    if (activeIndex < 0 && moreActive) activeIndex = items.length;

    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Container(
      height: 66,
      decoration: BoxDecoration(
        color: AdminColors.bottomBar,
        border: Border(top: BorderSide(color: AdminColors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slot = constraints.maxWidth / (items.length + 1);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              if (activeIndex >= 0)
                AnimatedPositioned(
                  duration: reduce ? Duration.zero : _navSlideDuration,
                  curve: Curves.easeInOutCubic,
                  left: slot * activeIndex + (slot - 46) / 2,
                  top: 5,
                  width: 46,
                  height: 32,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AdminColors.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              Row(
                children: [
                  for (final (item, badge) in items)
                    Expanded(
                      child: _BottomItem(
                        label: item.label,
                        icon: item.icon,
                        active: _active(loc, item.path),
                        badge: badge,
                        onTap: () => context.go(item.path),
                      ),
                    ),
                  Expanded(
                    child: _BottomItem(
                      label: 'More',
                      icon: Icons.more_horiz,
                      active: moreActive,
                      badge: 0,
                      onTap: onMore,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final int badge;
  final VoidCallback onTap;

  const _BottomItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                icon,
                size: label == 'More' ? 21 : 20,
                color: active ? AdminColors.accent : AdminColors.muted,
              ),
              if (badge > 0)
                Positioned(
                  right: -8,
                  top: -4,
                  child: Container(
                    width: 13,
                    height: 13,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AdminColors.amber,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$badge',
                      style: TextStyle(
                        fontSize: 7,
                        fontWeight: FontWeight.w800,
                        color: AdminColors.amberInk,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: active ? AdminColors.accent : AdminColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
