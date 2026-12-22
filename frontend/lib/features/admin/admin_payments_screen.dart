import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/admin.dart';
import '../../core/api/dio_client.dart';
import 'admin_colors.dart';
import 'admin_theme.dart';
import 'admin_ui.dart';

class AdminPaymentsScreen extends ConsumerStatefulWidget {
  final String? initialQuery;

  const AdminPaymentsScreen({super.key, this.initialQuery});

  @override
  ConsumerState<AdminPaymentsScreen> createState() => _AdminPaymentsScreenState();
}

class _AdminPaymentsScreenState extends ConsumerState<AdminPaymentsScreen> {
  late final TextEditingController _search;
  late String _status;
  String? _source;
  bool _loading = true;
  String? _error;
  AdminPaymentList? _data;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.initialQuery ?? '');
    _status = widget.initialQuery == null ? 'pending' : 'all';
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
      final res = await ref.read(dioProvider).get(
        '/admin/payments',
        queryParameters: {
          if (_status != 'all') 'status': _status,
          if (_source != null) 'source': _source,
          if (_search.text.trim().isNotEmpty) 'q': _search.text.trim(),
        },
      );
      if (!mounted) return;
      setState(() {
        _data = AdminPaymentList.fromJson((res.data as Map).cast<String, dynamic>());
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

  Future<void> _open(AdminPayment payment) async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _PaymentDialog(payment: payment),
    );
    if (changed == true) {
      ref.invalidate(adminOverviewProvider);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment queue updated.')),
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
                    title: 'Payments',
                    subtitle:
                        'One queue for bulk search, recruitment fees and memberships. Verify the real reference before activating anything.',
                    action: IconButton(
                      tooltip: 'Refresh',
                      onPressed: _load,
                      icon: Icon(Icons.refresh, size: 18),
                    ),
                  ),
                  _FilterBar(
                    status: _status,
                    source: _source,
                    search: _search,
                    counts: _data,
                    onStatus: (value) {
                      setState(() => _status = value);
                      _load();
                    },
                    onSource: (value) {
                      setState(() => _source = value);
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
                      title: 'Could not load payments',
                      message: _error!,
                      action: ElevatedButton(
                        onPressed: _load,
                        child: Text('Retry'),
                      ),
                    )
                  else if ((_data?.items ?? []).isEmpty)
                    AdminEmpty(
                      icon: Icons.task_alt,
                      title: _status == 'pending'
                          ? 'No pending payments. Nice work.'
                          : 'No payments match these filters.',
                      message: _status == 'pending'
                          ? 'New manual references will appear here as soon as a buyer submits them.'
                          : 'Try another status or clear the search.',
                    )
                  else if (wide)
                    _PaymentTable(
                      items: _data!.items,
                      onTap: _open,
                    )
                  else
                    Column(
                      children: [
                        for (final payment in _data!.items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _PaymentCard(
                              payment: payment,
                              onTap: () => _open(payment),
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

class _FilterBar extends StatelessWidget {
  final String status;
  final String? source;
  final TextEditingController search;
  final AdminPaymentList? counts;
  final ValueChanged<String> onStatus;
  final ValueChanged<String?> onSource;
  final VoidCallback onSearch;

  const _FilterBar({
    required this.status,
    required this.source,
    required this.search,
    required this.counts,
    required this.onStatus,
    required this.onSource,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    final options = [
      ('pending', 'Pending ${counts?.pending ?? 0}'),
      ('verified', 'Verified ${counts?.verified ?? 0}'),
      ('rejected', 'Rejected ${counts?.rejected ?? 0}'),
      ('all', 'All'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final option in options)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _TabChip(
                    label: option.$2,
                    active: status == option.$1,
                    onTap: () => onStatus(option.$1),
                  ),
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
                    hintText: 'Search reference, name or item…',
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
                  value: source,
                  dropdownColor: AdminColors.panel,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: AdminColors.text,
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('All types')),
                    DropdownMenuItem(
                      value: 'bulk_search',
                      child: Text('Bulk search'),
                    ),
                    DropdownMenuItem(
                      value: 'recruitment',
                      child: Text('Recruitment fees'),
                    ),
                    DropdownMenuItem(
                      value: 'membership',
                      child: Text('Memberships'),
                    ),
                  ],
                  onChanged: onSource,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AdminColors.accentSoft : AdminColors.panel,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active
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
            color: active ? AdminColors.accent : AdminColors.muted,
          ),
        ),
      ),
    );
  }
}

class _PaymentTable extends StatelessWidget {
  final List<AdminPayment> items;
  final ValueChanged<AdminPayment> onTap;

  const _PaymentTable({required this.items, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AdminPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: _TableHead(),
          ),
          Divider(height: 1, color: AdminColors.border),
          for (var i = 0; i < items.length; i++) ...[
            InkWell(
              onTap: () => onTap(items[i]),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: _TableRow(payment: items[i]),
              ),
            ),
            if (i != items.length - 1)
              Divider(height: 1, color: AdminColors.borderSoft),
          ],
        ],
      ),
    );
  }
}

class _TableHead extends StatelessWidget {
  const _TableHead();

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
        Expanded(
          flex: 2,
          child: Text('DATE', style: style, textAlign: TextAlign.center),
        ),
        Expanded(
          flex: 3,
          child: Text('FROM', style: style, textAlign: TextAlign.center),
        ),
        Expanded(
          flex: 4,
          child: Text('ITEM', style: style, textAlign: TextAlign.center),
        ),
        SizedBox(
          width: 88,
          child: Text('AMOUNT', style: style, textAlign: TextAlign.center),
        ),
        SizedBox(
          width: 92,
          child: Text('STATUS', style: style, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

class _TableRow extends StatelessWidget {
  final AdminPayment payment;

  const _TableRow({required this.payment});

  @override
  Widget build(BuildContext context) {
    final late = payment.isPending && payment.waitingHours >= 24;
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            adminAgo(payment.createdAt),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: AdminColors.muted,
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                payment.payerName,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                payment.payerEmail,
                textAlign: TextAlign.center,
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
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                payment.item,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontFamily: 'Inter', fontSize: 11.5),
              ),
              Text(
                payment.paymentReference ?? 'No reference submitted',
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9.5,
                  color: payment.paymentReference == null
                      ? AdminColors.muted2
                      : AdminColors.muted,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          width: 88,
          child: Text(
            adminMoney(payment.amount),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AdminColors.accent,
            ),
          ),
        ),
        SizedBox(
          width: 92,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AdminStatusPill(payment.status),
              if (late) ...[
                SizedBox(height: 3),
                Text(
                  'Waiting ${payment.waitingHours}h',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 8.5,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.red,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final AdminPayment payment;
  final VoidCallback onTap;

  const _PaymentCard({required this.payment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AdminPanel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  payment.item,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(width: 8),
              AdminStatusPill(payment.status),
            ],
          ),
          SizedBox(height: 5),
          Text(
            '${payment.payerName} · ${adminMoney(payment.amount)}',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              color: AdminColors.muted,
            ),
          ),
          SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  payment.paymentReference ?? 'No reference submitted',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: AdminColors.muted2,
                  ),
                ),
              ),
              Text(
                adminAgo(payment.createdAt),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  color: AdminColors.muted2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentDialog extends ConsumerStatefulWidget {
  final AdminPayment payment;

  const _PaymentDialog({required this.payment});

  @override
  ConsumerState<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<_PaymentDialog> {
  final _reference = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_reference.text.trim().isEmpty) {
      setState(() => _error = 'Enter the real payment reference first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(dioProvider).post(
        '/admin/payments/${widget.payment.source}/${widget.payment.referenceId}/verify',
        data: {'provider_reference': _reference.text.trim()},
      );
      if (mounted) Navigator.pop(context, true);
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _error = parseDioError(e).message;
          _busy = false;
        });
      }
    }
  }

  Future<void> _reject() async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminColors.panel,
        title: Text('Reject payment'),
        content: TextField(
          controller: reason,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: 'Reason (required)',
            hintText: 'Wrong amount, duplicate reference, unreadable proof…',
          ),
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
            child: Text('Reject'),
          ),
        ],
      ),
    );
    if (ok != true) {
      reason.dispose();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(dioProvider).post(
        '/admin/payments/${widget.payment.source}/${widget.payment.referenceId}/reject',
        data: {'reason': reason.text.trim()},
      );
      if (mounted) Navigator.pop(context, true);
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _error = parseDioError(e).message;
          _busy = false;
        });
      }
    } finally {
      reason.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.payment;
    final pending = p.isPending;
    return Dialog(
      backgroundColor: AdminColors.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 540),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      p.item,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  AdminStatusPill(p.status),
                ],
              ),
              SizedBox(height: 4),
              Text(
                '${switch (p.source) {
                  'bulk_search' => 'Bulk search',
                  'membership' => 'Membership',
                  _ => 'Recruitment fee',
                }} · ${adminMoney(p.amount)}',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  color: AdminColors.muted,
                ),
              ),
              SizedBox(height: 14),
              _DetailRow(label: 'Buyer', value: p.payerName),
              _DetailRow(label: 'Email', value: p.payerEmail),
              _DetailRow(
                label: 'Reference submitted',
                value: p.paymentReference ?? 'None',
              ),
              _DetailRow(label: 'Created', value: adminAgo(p.createdAt)),
              if (p.isPending && p.waitingHours >= 24)
                _DetailRow(
                  label: 'Waiting',
                  value: '${p.waitingHours}h — older than 24h',
                  danger: true,
                ),
              if (pending) ...[
                SizedBox(height: 16),
                TextField(
                  controller: _reference,
                  style: TextStyle(fontFamily: 'Inter', fontSize: 12.5),
                  decoration: InputDecoration(
                    labelText: 'Reference entered by admin',
                    hintText: 'Match this against the GCash / bank record',
                  ),
                ),
                if (_error != null) ...[
                  SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: AdminColors.red,
                    ),
                  ),
                ],
                SizedBox(height: 16),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: _busy ? null : _reject,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AdminColors.red,
                        side: BorderSide(
                          color: AdminColors.red.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text('Reject…'),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _busy ? null : _verify,
                        child: _busy
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AdminColors.accentInk,
                                ),
                              )
                            : Text('Verify and activate'),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                Text(
                  'Verification activates the purchase immediately and writes an audit entry. It cannot be undone from the queue.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9.5,
                    height: 1.5,
                    color: AdminColors.muted2,
                  ),
                ),
              ],
              SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy ? null : () => Navigator.pop(context, false),
                  child: Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool danger;

  const _DetailRow({
    required this.label,
    required this.value,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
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
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                color: danger ? AdminColors.red : AdminColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
