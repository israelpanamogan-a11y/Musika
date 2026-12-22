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

class AdminUserDetailScreen extends ConsumerStatefulWidget {
  final String userId;

  const AdminUserDetailScreen({super.key, required this.userId});

  @override
  ConsumerState<AdminUserDetailScreen> createState() =>
      _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends ConsumerState<AdminUserDetailScreen> {
  AdminUserDetail? _user;
  bool _loading = true;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(dioProvider).get('/admin/users/${widget.userId}');
      if (!mounted) return;
      setState(() {
        _user = AdminUserDetail.fromJson((res.data as Map).cast<String, dynamic>());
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

  Future<void> _post(String action, {Map<String, dynamic>? body}) async {
    setState(() => _busy = true);
    try {
      await ref.read(dioProvider).post(
        '/admin/users/${widget.userId}/$action',
        data: body,
      );
      ref.invalidate(adminOverviewProvider);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('User ${action.replaceAll('-', ' ')} complete.')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(parseDioError(e).message)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _suspend() async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminColors.panel,
        title: Text('Suspend account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'The user is logged out everywhere and cannot sign in until reinstated.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.5,
                color: AdminColors.muted,
              ),
            ),
            SizedBox(height: 12),
            TextField(
              controller: reason,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Reason (required)',
                hintText: 'Fake profile, abusive behaviour, payment fraud…',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (reason.text.trim().length < 3) return;
              Navigator.pop(context, true);
            },
            child: Text('Suspend'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _post('suspend', body: {'reason': reason.text.trim()});
    }
    reason.dispose();
  }

  Future<void> _forceLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminColors.panel,
        title: Text('Force logout?'),
        content: Text(
          'Every refresh token for this account is revoked. The user must sign in again.',
          style: TextStyle(fontFamily: 'Inter', fontSize: 12, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Force logout'),
          ),
        ],
      ),
    );
    if (ok == true) await _post('force-logout');
  }

  Future<void> _sendReset() async {
    final user = _user;
    if (user == null) return;
    try {
      await ref.read(dioProvider).post(
        '/auth/forgot-password',
        data: {'email': user.email},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Password reset email requested.')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(parseDioError(e).message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild the page with the new palette when the admin theme changes.
    ref.watch(adminDarkProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return Padding(
          padding: EdgeInsets.all(wide ? 28 : 16),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 1100),
              child: _loading
                  ? Padding(
                      padding: EdgeInsets.only(top: 80),
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AdminColors.accent,
                        ),
                      ),
                    )
                  : _error != null
                      ? AdminEmpty(
                          icon: Icons.cloud_off_outlined,
                          title: 'Could not load this user',
                          message: _error!,
                          action: ElevatedButton(
                            onPressed: _load,
                            child: Text('Retry'),
                          ),
                        )
                      : _body(_user!),
            ),
          ),
        );
      },
    );
  }

  Widget _body(AdminUserDetail user) {
    final counts = user.counts;
    final statLabels = <String, String>{
      'gigs': 'Gigs posted',
      'open_gigs': 'Open gigs',
      'applications': 'Applications',
      'accepted': 'Accepted',
      'placements': 'Placements',
      'successful': 'Successful',
      'admin_actions': 'Admin actions',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => context.go('/admin/users'),
          icon: Icon(Icons.arrow_back, size: 15),
          label: Text('All users'),
        ),
        SizedBox(height: 4),
        AdminPanel(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserAvatar(
                    name: user.name,
                    radius: 28,
                    background: AdminColors.accentSoft,
                    foreground: AdminColors.accent,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                user.name,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 23,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.7,
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            AdminStatusPill(
                              user.isSuspended ? 'suspended' : 'active',
                            ),
                          ],
                        ),
                        SizedBox(height: 3),
                        Text(
                          '${user.role} · ${user.location} · joined ${adminAgo(user.createdAt)}',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.5,
                            color: AdminColors.muted,
                          ),
                        ),
                        Text(
                          user.email,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.5,
                            color: AdminColors.muted2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (user.isSuspended) ...[
                SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AdminColors.red.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: AdminColors.red.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    'Suspended: ${user.suspendedReason.isEmpty ? 'No reason recorded.' : user.suspendedReason}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      height: 1.5,
                      color: AdminColors.red,
                    ),
                  ),
                ),
              ],
              SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (user.isSuspended)
                    ElevatedButton.icon(
                      onPressed: _busy ? null : () => _post('reinstate'),
                      icon: Icon(Icons.lock_open, size: 16),
                      label: Text('Reinstate'),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _suspend,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AdminColors.red,
                        side: BorderSide(
                          color: AdminColors.red.withValues(alpha: 0.4),
                        ),
                      ),
                      icon: Icon(Icons.block, size: 16),
                      label: Text('Suspend'),
                    ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _forceLogout,
                    icon: Icon(Icons.logout, size: 16),
                    label: Text('Force logout'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _sendReset,
                    icon: Icon(Icons.mail_outline, size: 16),
                    label: Text('Send password reset'),
                  ),
                ],
              ),
            ],
          ),
        ),
        AdminSectionTitle('ACTIVITY SUMMARY'),
        LayoutBuilder(
          builder: (context, c) {
            final entries = counts.entries.toList();
            if (entries.isEmpty) {
              return AdminEmpty(
                icon: Icons.insights_outlined,
                title: 'No activity summary',
                message: 'This role has no tracked activity in the prototype.',
              );
            }
            final columns = c.maxWidth >= 900
                ? entries.length.clamp(1, 5)
                : c.maxWidth >= 560
                    ? 3
                    : 2;
            const gap = 10.0;
            final width = (c.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final entry in entries)
                  SizedBox(
                    width: width,
                    child: AdminStat(
                      label: statLabels[entry.key] ?? entry.key,
                      value: '${entry.value}',
                    ),
                  ),
              ],
            );
          },
        ),
        AdminSectionTitle('RECENT ACTIVITY'),
        if (user.recentActivity.isEmpty)
          AdminEmpty(
            icon: Icons.history_toggle_off,
            title: 'Nothing recorded yet',
            message: 'Gigs, applications, placements or admin actions will appear here.',
          )
        else
          AdminPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < user.recentActivity.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.recentActivity[i].label,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                user.recentActivity[i].meta,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 10,
                                  color: AdminColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          adminAgo(user.recentActivity[i].createdAt),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9.5,
                            color: AdminColors.muted2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i != user.recentActivity.length - 1)
                    Divider(height: 1, color: AdminColors.borderSoft),
                ],
              ],
            ),
          ),
        SizedBox(height: 24),
      ],
    );
  }
}
