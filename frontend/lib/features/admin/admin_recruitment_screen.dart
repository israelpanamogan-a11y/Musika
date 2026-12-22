// ignore_for_file: deprecated_member_use
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import 'admin_colors.dart';
import 'admin_theme.dart';
import '../../core/utils/format.dart';
import 'admin_ui.dart';

class AdminRecruitmentScreen extends ConsumerStatefulWidget {
  const AdminRecruitmentScreen({super.key});

  @override
  ConsumerState<AdminRecruitmentScreen> createState() =>
      _AdminRecruitmentScreenState();
}

class _AdminRecruitmentScreenState
    extends ConsumerState<AdminRecruitmentScreen> {
  bool _loading = true;
  String? _error;
  RecruitmentSummary? _summary;
  List<RecruitmentPlacement> _placements = [];
  bool _busy = false;
  String _filter = 'all';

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
      final dio = ref.read(dioProvider);
      final results = await Future.wait([
        dio.get('/admin/recruitment/summary'),
        dio.get('/admin/recruitment/placements'),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = RecruitmentSummary.fromJson(
          results[0].data as Map<String, dynamic>,
        );
        _placements = ((results[1].data as List?) ?? [])
            .map((e) => RecruitmentPlacement.fromJson(e as Map<String, dynamic>))
            .toList();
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

  Future<void> _post(
    RecruitmentPlacement placement,
    String action, {
    Map<String, dynamic>? body,
  }) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(dioProvider)
          .post('/admin/recruitment/placements/${placement.id}/$action', data: body);
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(parseDioError(e).message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _markPaid(RecruitmentPlacement placement) async {
    final controller = TextEditingController();
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminColors.panel,
        title: Text('Record fee payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'Payment reference',
                hintText: 'Bank / provider reference',
              ),
            ),
            SizedBox(height: 10),
            TextField(
              controller: note,
              decoration: InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              Navigator.pop(context, true);
            },
            child: Text('Mark paid'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _post(
        placement,
        'mark-paid',
        body: {
          'provider_reference': controller.text.trim(),
          'note': note.text.trim(),
        },
      );
    }
    controller.dispose();
    note.dispose();
  }

  Future<void> _dispute(RecruitmentPlacement placement) async {
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminColors.panel,
        title: Text('Flag placement as disputed'),
        content: TextField(
          controller: note,
          maxLines: 3,
          decoration: InputDecoration(labelText: 'Dispute note'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (note.text.trim().length < 3) return;
              Navigator.pop(context, true);
            },
            child: Text('Flag dispute'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _post(placement, 'dispute', body: {'note': note.text.trim()});
    }
    note.dispose();
  }

  Future<void> _correct(RecruitmentPlacement placement) async {
    final action = TextEditingController(text: 'Admin correction');
    final note = TextEditingController();
    String status = placement.status;
    String payment = placement.paymentStatus;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AdminColors.panel,
          title: Text('Correct placement record'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: action,
                  decoration: InputDecoration(labelText: 'Action'),
                ),
                SizedBox(height: 10),
                TextField(
                  controller: note,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: 'Reason / audit note'),
                ),
                SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: InputDecoration(labelText: 'Placement status'),
                  items: const [
                    'pending_musician',
                    'pending_client',
                    'confirmed',
                    'pending_verification',
                    'successful',
                    'disputed',
                    'declined',
                    'cancelled',
                  ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setDialogState(() => status = v ?? status),
                ),
                SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: payment,
                  decoration: InputDecoration(labelText: 'Payment status'),
                  items: const ['pending', 'paid', 'waived', 'refunded']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => payment = v ?? payment),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (action.text.trim().length < 3 || note.text.trim().length < 3) {
                  return;
                }
                Navigator.pop(context, true);
              },
              child: Text('Save correction'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await _post(
        placement,
        'correct',
        body: {
          'action': action.text.trim(),
          'note': note.text.trim(),
          'status': status,
          'payment_status': payment,
        },
      );
    }
    action.dispose();
    note.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild the page with the new palette when the admin theme changes.
    ref.watch(adminDarkProvider);
    final successful = _placements.where((p) => p.status == 'successful').length;
    final pending = _placements.where(_isPending).length;
    final filtered = switch (_filter) {
      'successful' => _placements.where((p) => p.status == 'successful').toList(),
      'pending' => _placements.where(_isPending).toList(),
      _ => _placements,
    };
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
                    title: 'Recruitment',
                    subtitle:
                        'Track placements and the ₱175 fee on each one. Review every placement, then record, flag or correct its fee.',
                    action: IconButton(
                      tooltip: 'Refresh',
                      onPressed: _load,
                      icon: Icon(Icons.refresh, size: 18),
                    ),
                  ),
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
                      title: 'Could not load recruitment',
                      message: _error!,
                      action: ElevatedButton(
                        onPressed: _load,
                        child: Text('Retry'),
                      ),
                    )
                  else ...[
                    _RecruitmentStats(summary: _summary),
                    SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.check_circle_outline,
                            size: 16,
                            color: AdminColors.accent,
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'A fee is recorded once per verified, successful placement. It stays pending until you verify the real payment reference.',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11.5,
                              height: 1.5,
                              color: AdminColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14),
                    Row(
                      children: [
                        _RecruitFilterChip(
                          label: 'All ${_placements.length}',
                          selected: _filter == 'all',
                          onTap: () => setState(() => _filter = 'all'),
                        ),
                        SizedBox(width: 8),
                        _RecruitFilterChip(
                          label: 'Successful $successful',
                          selected: _filter == 'successful',
                          onTap: () => setState(() => _filter = 'successful'),
                        ),
                        SizedBox(width: 8),
                        _RecruitFilterChip(
                          label: 'Pending $pending',
                          selected: _filter == 'pending',
                          onTap: () => setState(() => _filter = 'pending'),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    if (filtered.isEmpty)
                      AdminEmpty(
                        icon: Icons.badge_outlined,
                        title: 'No placements in this filter',
                        message: 'Successful and pending placements appear here.',
                      )
                    else
                      for (final p in filtered)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _AdminPlacementCard(
                            placement: p,
                            busy: _busy,
                            onVerify: () => _post(p, 'verify'),
                            onMarkPaid: () => _markPaid(p),
                            onDispute: () => _dispute(p),
                            onCorrect: () => _correct(p),
                          ),
                        ),
                  ],
                  SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  bool _isPending(RecruitmentPlacement p) => const {
        'pending_musician',
        'pending_client',
        'pending_verification',
        'confirmed',
        'disputed',
      }.contains(p.status);
}

class _RecruitmentStats extends StatelessWidget {
  final RecruitmentSummary? summary;
  const _RecruitmentStats({required this.summary});

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final tiles = [
      ('Successful placements', '${s?.successfulPlacements ?? 0}', false),
      ('Pending placements', '${s?.pendingPlacements ?? 0}', false),
      ('Fees recorded', formatPeso(s?.totalFees ?? 0), false),
      ('Fees pending', formatPeso(s?.pendingFees ?? 0), true),
      ('Musika earned', formatPeso(s?.paidFees ?? 0), false),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 700 ? 5 : c.maxWidth >= 460 ? 3 : 2;
        const gap = 12.0;
        final width = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < tiles.length; i++)
              SizedBox(
                width: width,
                child: _StatTile(
                  label: tiles[i].$1,
                  value: tiles[i].$2,
                  highlight: i == tiles.length - 1,
                  amber: tiles[i].$3,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  final bool amber;

  const _StatTile({
    required this.label,
    required this.value,
    this.highlight = false,
    this.amber = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 104,
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
      decoration: BoxDecoration(
        color: highlight
            ? AdminColors.accent.withValues(alpha: 0.055)
            : AdminColors.panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight
              ? AdminColors.accent.withValues(alpha: 0.28)
              : AdminColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: AdminColors.muted,
            ),
          ),
          Spacer(),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 25,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              color: highlight
                  ? AdminColors.accent
                  : amber
                      ? AdminColors.amber
                      : AdminColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecruitFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RecruitFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AdminColors.accentSoft : AdminColors.panel,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AdminColors.accent.withValues(alpha: 0.45)
                : AdminColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: selected ? AdminColors.accent : AdminColors.muted,
          ),
        ),
      ),
    );
  }
}

class _AdminPlacementCard extends StatelessWidget {
  final RecruitmentPlacement placement;
  final bool busy;
  final VoidCallback onVerify;
  final VoidCallback onMarkPaid;
  final VoidCallback onDispute;
  final VoidCallback onCorrect;

  const _AdminPlacementCard({
    required this.placement,
    required this.busy,
    required this.onVerify,
    required this.onMarkPaid,
    required this.onDispute,
    required this.onCorrect,
  });

  @override
  Widget build(BuildContext context) {
    final p = placement;
    final fee = p.feeTransaction;
    final feePaid = p.paymentStatus == 'paid' || fee?.status == 'paid';
    final feeStarted = fee != null;
    final statusColor = _statusColor(p.status);

    final actions = <Widget>[
      if (p.status == 'pending_verification')
        _MintAction(
          label: 'Verify placement',
          onPressed: busy ? null : onVerify,
        ),
      if (p.status == 'successful' && !feePaid)
        _MintAction(
          label: 'Record fee payment',
          onPressed: busy ? null : onMarkPaid,
        ),
      _OutlineAction(
        label: 'Flag dispute',
        onPressed: busy ? null : onDispute,
      ),
      _OutlineAction(
        label: 'Correct record',
        onPressed: busy ? null : onCorrect,
      ),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          p.projectName,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: AdminColors.text,
                          ),
                        ),
                        _SoftPill(
                          label: _titleCase(p.status.replaceAll('_', ' ')),
                          color: statusColor,
                        ),
                        _SoftPill(
                          label: feePaid
                              ? 'Fee paid'
                              : feeStarted
                                  ? 'Fee pending'
                                  : 'Fee not started',
                          color: feePaid
                              ? AdminColors.accent
                              : feeStarted
                                  ? AdminColors.amber
                                  : AdminColors.muted2,
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: p.recruiterName ?? 'Recruiter',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AdminColors.text,
                            ),
                          ),
                          TextSpan(text: ' placed '),
                          TextSpan(
                            text: p.musicianName ?? 'Musician',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AdminColors.text,
                            ),
                          ),
                          TextSpan(text: ' at '),
                          TextSpan(
                            text: p.clientName ?? 'Hiring client',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AdminColors.text,
                            ),
                          ),
                        ],
                      ),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: AdminColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatPeso(p.feeAmount),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: AdminColors.accent,
                    ),
                  ),
                  Text(
                    'Placement fee',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 9.5,
                      color: AdminColors.muted2,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: AdminColors.borderSoft),
          ),
          LayoutBuilder(
            builder: (context, c) {
              final columns = c.maxWidth >= 760 ? 4 : 2;
              const gap = 12.0;
              final width = (c.maxWidth - gap * (columns - 1)) / columns;
              final tx = _transactionLabel(fee);
              return Wrap(
                spacing: gap,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: _Fact(
                      label: 'Compensation',
                      value: p.compensation == null
                          ? '—'
                          : formatPeso(p.compensation!),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _Fact(
                      label: 'Fee payer',
                      value: _titleCase(p.feePayer),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _Fact(
                      label: 'Created',
                      value: formatDateShort(p.createdAt),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _Fact(
                      label: 'Transaction',
                      value: tx.$1,
                      color: tx.$2,
                    ),
                  ),
                ],
              );
            },
          ),
          if (p.audits.isNotEmpty) ...[
            SizedBox(height: 12),
            Text(
              'Audit: ${p.audits.reversed.map((a) => a.action).join(' → ')}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                color: AdminColors.muted2,
              ),
            ),
          ],
          SizedBox(height: 14),
          Wrap(spacing: 9, runSpacing: 9, children: actions),
        ],
      ),
    );
  }
}

class _SoftPill extends StatelessWidget {
  final String label;
  final Color color;

  const _SoftPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _Fact({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 9.5,
            color: AdminColors.muted2,
          ),
        ),
        SizedBox(height: 4),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: color ?? AdminColors.text,
          ),
        ),
      ],
    );
  }
}

class _MintAction extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _MintAction({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AdminColors.accent,
        foregroundColor: AdminColors.accentInk,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: StadiumBorder(),
        textStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: Text(label),
    );
  }
}

class _OutlineAction extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _OutlineAction({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AdminColors.text,
        side: BorderSide(color: AdminColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: StadiumBorder(),
        textStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Text(label),
    );
  }
}

String _titleCase(String value) {
  return value
      .split(' ')
      .map((word) => word.isEmpty
          ? word
          : word[0].toUpperCase() + word.substring(1))
      .join(' ');
}

(String, Color) _transactionLabel(RecruitmentFeeTransaction? fee) {
  if (fee == null) return ('Not started', AdminColors.muted2);
  final ref = fee.providerReference;
  if (fee.status == 'paid') {
    return (
      ref == null || ref.isEmpty ? 'Paid' : 'Paid · $ref',
      AdminColors.accent,
    );
  }
  if (fee.status == 'pending') {
    return (
      ref == null || ref.isEmpty ? 'Pending, no reference' : 'Pending · $ref',
      AdminColors.amber,
    );
  }
  return (_titleCase(fee.status), AdminColors.muted);
}

Color _statusColor(String status) => switch (status) {
      'successful' => AdminColors.accent,
      'confirmed' => AdminColors.accent,
      'pending_verification' => AdminColors.amber,
      'disputed' => AdminColors.red,
      'declined' || 'cancelled' => AdminColors.red,
      _ => AdminColors.muted2,
    };
