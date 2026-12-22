import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/admin.dart';
import '../../core/api/dio_client.dart';
import 'admin_colors.dart';
import 'admin_theme.dart';
import '../../core/widgets/musika_widgets.dart';
import 'admin_ui.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  final String? initialQuery;

  const AdminUsersScreen({super.key, this.initialQuery});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  late final TextEditingController _search;
  String? _role;
  String? _status;
  String? _location;
  bool _loading = true;
  String? _error;
  List<AdminUser> _users = [];
  List<AdminUser> _allUsers = [];

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.initialQuery ?? '');
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      final results = await Future.wait([
        dio.get(
          '/admin/users',
          queryParameters: {
            if (_role != null) 'role': _role,
            if (_status != null) 'status': _status,
            if (_search.text.trim().isNotEmpty) 'q': _search.text.trim(),
          },
        ),
        dio.get('/admin/users'),
      ]);
      if (!mounted) return;
      List<AdminUser> parse(dynamic data) => ((data as List?) ?? [])
          .map((e) => AdminUser.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
      final users = parse(results[0].data);
      setState(() {
        _allUsers = parse(results[1].data);
        _users = _location == null
            ? users
            : users.where((u) => u.location == _location).toList();
        _loading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = parseDioError(e).message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild the page with the new palette when the admin theme changes.
    ref.watch(adminDarkProvider);
    final counts = {
      'all': _allUsers.length,
      'musician': _allUsers.where((u) => u.role == 'musician').length,
      'client': _allUsers.where((u) => u.role == 'client').length,
      'recruiter': _allUsers.where((u) => u.role == 'recruiter').length,
      'admin': _allUsers.where((u) => u.role == 'admin').length,
      'suspended': _allUsers.where((u) => u.isSuspended).length,
    };
    final locations = _allUsers.map((u) => u.location).where((l) => l.isNotEmpty).toSet().toList()
      ..sort();
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 700;
        return Padding(
          padding: EdgeInsets.all(wide ? 28 : 16),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 1180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminPageHeader(
                    title: 'Users',
                    subtitle:
                        'Search accounts, inspect activity and suspend or force-logout when needed. Admin never sees passwords.',
                    action: IconButton(
                      tooltip: 'Refresh',
                      onPressed: _load,
                      icon: Icon(Icons.refresh, size: 18),
                    ),
                  ),
                  _Filters(
                    role: _role,
                    status: _status,
                    location: _location,
                    counts: counts,
                    locations: locations,
                    search: _search,
                    onRole: (value) {
                      setState(() {
                        _role = value;
                        _status = null;
                      });
                      _load();
                    },
                    onStatus: (value) {
                      setState(() {
                        _status = value;
                        _role = null;
                      });
                      _load();
                    },
                    onLocation: (value) {
                      setState(() => _location = value);
                      _load();
                    },
                    onSearch: _load,
                  ),
                  SizedBox(height: 12),
                  if (_loading)
                    Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AdminColors.accent,
                        ),
                      ),
                    )
                  else if (_error != null)
                    AdminEmpty(
                      icon: Icons.cloud_off_outlined,
                      title: 'Could not load users',
                      message: _error!,
                      action: ElevatedButton(onPressed: _load, child: Text('Retry')),
                    )
                  else if (_users.isEmpty)
                    AdminEmpty(
                      icon: Icons.person_search_outlined,
                      title: 'No users match these filters',
                      message: 'Try another role, status or search term.',
                    )
                  else if (wide)
                    AdminPanel(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(14, 12, 14, 10),
                            child: _UserTableHead(),
                          ),
                          Divider(height: 1, color: AdminColors.border),
                          for (var i = 0; i < _users.length; i++) ...[
                            InkWell(
                              onTap: () => context.go('/admin/users/${_users[i].id}'),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                                child: _UserTableRow(user: _users[i]),
                              ),
                            ),
                            if (i != _users.length - 1)
                              Divider(height: 1, color: AdminColors.borderSoft),
                          ],
                        ],
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (final user in _users)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: AdminPanel(
                              onTap: () => context.go('/admin/users/${user.id}'),
                              child: Row(
                                children: [
                                  UserAvatar(
                                    name: user.name,
                                    radius: 19,
                                    background: AdminColors.accentSoft,
                                    foreground: AdminColors.accent,
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          user.name,
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          '${user.role} · ${user.location}',
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 10,
                                            color: AdminColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  AdminStatusPill(
                                    user.isSuspended ? 'suspended' : 'active',
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Filters extends StatelessWidget {
  final String? role;
  final String? status;
  final String? location;
  final Map<String, int> counts;
  final List<String> locations;
  final TextEditingController search;
  final ValueChanged<String?> onRole;
  final ValueChanged<String?> onStatus;
  final ValueChanged<String?> onLocation;
  final VoidCallback onSearch;

  const _Filters({
    required this.role,
    required this.status,
    required this.location,
    required this.counts,
    required this.locations,
    required this.search,
    required this.onRole,
    required this.onStatus,
    required this.onLocation,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    final roles = [
      (null, 'All ${counts['all'] ?? 0}'),
      ('musician', 'Musicians ${counts['musician'] ?? 0}'),
      ('client', 'Clients ${counts['client'] ?? 0}'),
      ('recruiter', 'Recruiters ${counts['recruiter'] ?? 0}'),
      ('admin', 'Admins ${counts['admin'] ?? 0}'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (value, label) in roles)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _FilterChip(
                    label: label,
                    active: role == value && status == null,
                    onTap: () => onRole(value),
                  ),
                ),
              SizedBox(width: 4),
              Container(width: 1, height: 22, color: AdminColors.border),
              SizedBox(width: 12),
              _FilterChip(
                label: 'Suspended ${counts['suspended'] ?? 0}',
                active: status == 'suspended',
                danger: true,
                onTap: () => onStatus(status == 'suspended' ? null : 'suspended'),
              ),
            ],
          ),
        ),
        SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 40,
                child: TextField(
                  controller: search,
                  onSubmitted: (_) => onSearch(),
                  style: TextStyle(fontFamily: 'Inter', fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Search name or email',
                    hintStyle: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: AdminColors.muted2,
                    ),
                    prefixIcon: Icon(Icons.search, size: 17),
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
            SizedBox(width: 10),
            SizedBox(
              height: 40,
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String?>(
                  value: location,
                  dropdownColor: AdminColors.panel,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: AdminColors.text,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text('All locations'),
                    ),
                    for (final value in locations)
                      DropdownMenuItem(value: value, child: Text(value)),
                  ],
                  onChanged: onLocation,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool danger;

  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final tone = danger ? AdminColors.red : AdminColors.accent;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? tone.withValues(alpha: 0.12) : AdminColors.panel,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? tone.withValues(alpha: 0.45) : AdminColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: active ? tone : AdminColors.muted,
          ),
        ),
      ),
    );
  }
}

class _UserTableHead extends StatelessWidget {
  const _UserTableHead();

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'Inter',
      fontSize: 10,
      fontWeight: FontWeight.w500,
      color: AdminColors.muted2,
    );
    return Row(
      children: [
        Expanded(flex: 5, child: Text('Name', style: style, textAlign: TextAlign.center)),
        Expanded(flex: 2, child: Text('Role', style: style, textAlign: TextAlign.center)),
        Expanded(
          flex: 2,
          child: Text('Location', style: style, textAlign: TextAlign.center),
        ),
        Expanded(flex: 2, child: Text('Joined', style: style, textAlign: TextAlign.center)),
        SizedBox(
          width: 100,
          child: Text('Status', style: style, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

class _UserTableRow extends StatelessWidget {
  final AdminUser user;

  const _UserTableRow({required this.user});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Row(
            children: [
              UserAvatar(
                name: user.name,
                radius: 16,
                background: AdminColors.accentSoft,
                foreground: AdminColors.accent,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      user.email,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9.5,
                        color: AdminColors.muted2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: Center(
            child: _SoftTag(
              label: _titleCase(user.role),
              color: user.role == 'admin'
                  ? AdminColors.accent
                  : AdminColors.muted2,
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            user.location,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: AdminColors.text,
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            adminAgo(user.createdAt),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              color: AdminColors.muted,
            ),
          ),
        ),
        SizedBox(
          width: 100,
          child: Center(
            child: _SoftTag(
              label: user.isSuspended ? 'Suspended' : 'Active',
              color: user.isSuspended ? AdminColors.red : AdminColors.accent,
            ),
          ),
        ),
      ],
    );
  }
}

class _SoftTag extends StatelessWidget {
  final String label;
  final Color color;

  const _SoftTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

String _titleCase(String value) => value
    .split('_')
    .map((word) => word.isEmpty ? word : word[0].toUpperCase() + word.substring(1))
    .join(' ');
