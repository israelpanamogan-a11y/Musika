import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/admin.dart';
import '../../core/api/dio_client.dart';
import 'admin_colors.dart';
import 'admin_theme.dart';
import '../../core/utils/download_file.dart';
import '../../core/widgets/animated_results.dart';
import 'admin_ui.dart';

class AdminAuditScreen extends ConsumerStatefulWidget {
  const AdminAuditScreen({super.key});

  @override
  ConsumerState<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends ConsumerState<AdminAuditScreen> {
  String? _action;
  late Future<List<AdminAuditEntry>> _future;
  List<AdminAuditEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<List<AdminAuditEntry>> _fetch() async {
    final res = await ref.read(dioProvider).get(
      '/admin/audit',
      queryParameters: {if (_action != null) 'action': _action},
    );
    return ((res.data as List?) ?? [])
        .map((e) => AdminAuditEntry.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  void _reload() {
    setState(() => _future = _fetch());
  }

  void _selectAction(String? value) {
    if (value == _action) return;
    setState(() {
      _action = value;
      _future = _fetch();
    });
  }

  void _export() {
    final rows = <List<String>>[
      ['time', 'admin', 'email', 'action', 'target_type', 'target_id', 'summary'],
      for (final entry in _entries)
        [
          entry.createdAt.toIso8601String(),
          entry.adminName,
          entry.adminEmail,
          entry.action,
          entry.targetType,
          entry.targetId,
          entry.summary,
        ],
    ];
    final csv = rows
        .map((row) => row.map((cell) => '"${cell.replaceAll('"', '""')}"').join(','))
        .join('\n');
    downloadTextFile('musika-admin-audit.csv', csv);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Audit log exported as CSV.')),
    );
  }

  void _showEntry(AdminAuditEntry entry) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminColors.panel,
        title: Text(entry.action.replaceAll('_', ' ')),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.summary,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    height: 1.55,
                  ),
                ),
                SizedBox(height: 14),
                _kv('Admin', '${entry.adminName} (${entry.adminEmail})'),
                _kv('Target', '${entry.targetType} ${entry.targetId}'),
                _kv('When', entry.createdAt.toString()),
                if (entry.before != null) ...[
                  SizedBox(height: 10),
                  _DialogLabel('BEFORE'),
                  Text(
                    entry.before.toString(),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      height: 1.5,
                      color: AdminColors.muted,
                    ),
                  ),
                ],
                if (entry.after != null) ...[
                  SizedBox(height: 10),
                  _DialogLabel('AFTER'),
                  Text(
                    entry.after.toString(),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      height: 1.5,
                      color: AdminColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _kv(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                color: AdminColors.muted2,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontFamily: 'Inter', fontSize: 11.5),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild the page with the new palette when the admin theme changes.
    ref.watch(adminDarkProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 860;
        return Padding(
          padding: EdgeInsets.all(wide ? 28 : 16),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 1180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminPageHeader(
                    title: 'Audit log',
                    subtitle:
                        'Read-only record of every admin action: who, what, target, before and after. Nothing here can be edited or deleted.',
                    action: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _export,
                          icon: Icon(Icons.download, size: 15),
                          label: Text('Export CSV'),
                        ),
                        SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Refresh',
                          onPressed: _reload,
                          icon: Icon(Icons.refresh, size: 18),
                        ),
                      ],
                    ),
                  ),
                  _ActionFilter(action: _action, onChanged: _selectAction),
                  SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: AnimatedResults<List<AdminAuditEntry>>(
                      future: _future,
                      resultsKey: _action ?? 'all',
                      loadingLabel: 'Loading audit log…',
                      isEmpty: (entries) => entries.isEmpty,
                      onData: (entries) => _entries = entries,
                      errorBuilder: (context, error) => AdminEmpty(
                        icon: Icons.cloud_off_outlined,
                        title: 'Could not load the audit log',
                        message: error is DioException
                            ? parseDioError(error).message
                            : '$error',
                        action: ElevatedButton(
                          onPressed: _reload,
                          child: Text('Retry'),
                        ),
                      ),
                      builder: (context, entries) {
                        if (entries.isEmpty) {
                          return AdminEmpty(
                            icon: Icons.history_toggle_off,
                            title: 'No audit entries yet',
                            message:
                                'Verify a payment, suspend a user or change monetization to create the first entry.',
                          );
                        }
                        return SizedBox(
                          width: double.infinity,
                          child: _AuditTable(
                            entries: entries,
                            wide: wide,
                            onTap: _showEntry,
                          ),
                        );
                      },
                    ),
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

class _ActionFilter extends StatelessWidget {
  final String? action;
  final ValueChanged<String?> onChanged;

  const _ActionFilter({required this.action, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const options = [
      (null, 'All actions'),
      ('payment_verified', 'Payment verified'),
      ('payment_rejected', 'Payment rejected'),
      ('user_suspended', 'User suspended'),
      ('monetization_updated', 'Monetization'),
      ('placement_verified', 'Placement verified'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (value, label) in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _AuditChip(
                label: label,
                selected: action == value,
                onTap: () => onChanged(value),
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact audit filter with the same green fill/glow and press spring as the
/// shared filter pills on the other role screens, sized for the dense admin bar.
class _AuditChip extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AuditChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_AuditChip> createState() => _AuditChipState();
}

class _AuditChipState extends State<_AuditChip>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final active = widget.selected;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: reduce ? Duration.zero : Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: active ? AdminColors.accent : AdminColors.panel,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active
                  ? AdminColors.accent
                  : (_hover ? AdminColors.muted2 : AdminColors.border),
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: AdminColors.accent.withValues(alpha: 0.18),
                      blurRadius: 14,
                    ),
                  ]
                : null,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: widget.onTap,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: AnimatedDefaultTextStyle(
                duration: reduce ? Duration.zero : Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: active ? AdminColors.accentInk : AdminColors.muted,
                ),
                child: Text(widget.label),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuditTable extends StatelessWidget {
  final List<AdminAuditEntry> entries;
  final bool wide;
  final ValueChanged<AdminAuditEntry> onTap;

  const _AuditTable({
    required this.entries,
    required this.wide,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AdminPanel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide)
            Padding(
              padding: EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: _AuditHead(),
            ),
          if (wide) Divider(height: 1, color: AdminColors.border),
          for (var i = 0; i < entries.length; i++) ...[
            StaggeredReveal(
              index: i,
              child: InkWell(
                onTap: () => onTap(entries[i]),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                  child: wide
                      ? _AuditRow(entry: entries[i])
                      : _AuditCard(entry: entries[i]),
                ),
              ),
            ),
            if (i != entries.length - 1)
              Divider(height: 1, color: AdminColors.borderSoft),
          ],
        ],
      ),
    );
  }
}

class _AuditHead extends StatelessWidget {
  const _AuditHead();

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'Inter',
      fontSize: 9,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.8,
      color: AdminColors.muted2,
    );
    return Row(
      children: [
        SizedBox(width: 110, child: Text('TIME', style: style)),
        SizedBox(width: 130, child: Text('ADMIN', style: style)),
        SizedBox(width: 150, child: Text('ACTION', style: style)),
        Expanded(child: Text('SUMMARY', style: style)),
      ],
    );
  }
}

class _AuditRow extends StatelessWidget {
  final AdminAuditEntry entry;

  const _AuditRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            adminAgo(entry.createdAt),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              color: AdminColors.muted,
            ),
          ),
        ),
        SizedBox(
          width: 130,
          child: Text(
            entry.adminName,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: 'Inter', fontSize: 11),
          ),
        ),
        SizedBox(
          width: 150,
          child: Text(
            entry.action.replaceAll('_', ' '),
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AdminColors.accent,
            ),
          ),
        ),
        Expanded(
          child: Text(
            entry.summary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              height: 1.45,
              color: AdminColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

class _AuditCard extends StatelessWidget {
  final AdminAuditEntry entry;

  const _AuditCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          entry.action.replaceAll('_', ' '),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AdminColors.accent,
          ),
        ),
        SizedBox(height: 3),
        Text(
          entry.summary,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            height: 1.45,
          ),
        ),
        SizedBox(height: 3),
        Text(
          '${entry.adminName} · ${adminAgo(entry.createdAt)}',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 9.5,
            color: AdminColors.muted2,
          ),
        ),
      ],
    );
  }
}

class _DialogLabel extends StatelessWidget {
  final String text;

  const _DialogLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 9,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
        color: AdminColors.muted2,
      ),
    );
  }
}
