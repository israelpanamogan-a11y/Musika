import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';

class BulkSearchHomeScreen extends ConsumerStatefulWidget {
  const BulkSearchHomeScreen({super.key});

  @override
  ConsumerState<BulkSearchHomeScreen> createState() =>
      _BulkSearchHomeScreenState();
}

class _BulkSearchHomeScreenState extends ConsumerState<BulkSearchHomeScreen> {
  late Future<BulkSearchOverview> _future;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<BulkSearchOverview> _load() async {
    final res = await ref.read(dioProvider).get('/bulk-search');
    return BulkSearchOverview.fromJson(res.data as Map<String, dynamic>);
  }

  void _reload() => setState(() {
    _future = _load();
  });

  Future<void> _purchase(BulkSearchPackage package) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _OrderDialog(package: package),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final res = await ref.read(dioProvider).post(
        '/bulk-search/purchases',
        data: {'package_code': package.code},
      );
      final purchase = BulkSearchPurchase.fromJson(
        res.data as Map<String, dynamic>,
      );
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (_) => _PaymentPendingDialog(purchase: purchase),
        );
        _reload();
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

  Future<void> _start(BulkSearchPurchase purchase) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _StartSearchDialog(purchase: purchase),
    );
    if (title == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final res = await ref.read(dioProvider).post(
        '/bulk-search/sessions',
        data: {'purchase_id': purchase.id, 'title': title},
      );
      final session = BulkSearchSessionSummary.fromJson(
        res.data as Map<String, dynamic>,
      );
      if (mounted) context.go('/bulk-search/sessions/${session.id}');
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

  @override
  Widget build(BuildContext context) {
    return pagePadding(
      maxWidth: 1100,
      child: FutureBuilder<BulkSearchOverview>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const LoadingView(label: 'Loading bulk search…');
          }
          if (snap.hasError || !snap.hasData) {
            return ErrorView(
              message: snap.error is DioException
                  ? parseDioError(snap.error! as DioException).message
                  : 'Could not load Bulk Talent Search.',
              onRetry: _reload,
            );
          }
          final data = snap.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHead(
                eyebrow: 'Premium recruitment tool',
                title: 'Bulk Talent Search',
                subtitle:
                    'Discover, filter, compare, shortlist and invite multiple musicians '
                    'in one focused search. One-time packages, not a subscription.',
                titleSize: 44,
                padding: const EdgeInsets.only(bottom: 22),
                action: OutlinedButton(
                  onPressed: _busy ? null : _reload,
                  child: const Text('Refresh'),
                ),
              ),
              _CreditsBanner(overview: data),
              const SizedBox(height: 24),
              const _SectionTitle('Packages'),
              const SizedBox(height: 12),
              _PackageGrid(
                packages: data.packages,
                busy: _busy,
                onPurchase: _purchase,
              ),
              const SizedBox(height: 28),
              const _SectionTitle('Your purchases'),
              const SizedBox(height: 12),
              if (data.purchases.isEmpty)
                const _EmptyCard(
                  title: 'No purchases yet',
                  hint: 'Choose a package above to start a one-time bulk search.',
                )
              else
                for (final purchase in data.purchases)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PurchaseRow(
                      purchase: purchase,
                      busy: _busy,
                      onStart: () => _start(purchase),
                    ),
                  ),
              const SizedBox(height: 28),
              const _SectionTitle('Previous bulk searches'),
              const SizedBox(height: 12),
              if (data.sessions.isEmpty)
                const _EmptyCard(
                  title: 'No bulk searches yet',
                  hint: 'A paid purchase gives you one search session with a shortlist allowance.',
                )
              else
                for (final session in data.sessions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SessionRow(session: session),
                  ),
              const SizedBox(height: 18),
              const Text(
                'Payment note: this prototype has no online payment gateway. '
                'A purchase stays pending until an administrator verifies the '
                'real payment reference. No package is activated by the '
                'frontend alone.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  height: 1.5,
                  color: MusikaColors.muted2,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontFamily: 'Inter',
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.4,
      color: MusikaColors.muted2,
    ),
  );
}

class _CreditsBanner extends StatelessWidget {
  final BulkSearchOverview overview;
  const _CreditsBanner({required this.overview});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: MusikaColors.accentSoft,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: MusikaColors.accent.withValues(alpha: 0.35)),
    ),
    child: Row(
      children: [
        const Icon(Icons.workspace_premium_outlined, color: MusikaColors.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            overview.availableCredits > 0
                ? 'You have ${overview.availableCredits} paid search credit'
                    '${overview.availableCredits == 1 ? '' : 's'}. Start a new search from your purchases below.'
                : 'No paid search credit yet. Choose a package to begin.',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 1.45,
              fontWeight: FontWeight.w600,
              color: MusikaColors.text,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PackageGrid extends StatelessWidget {
  final List<BulkSearchPackage> packages;
  final bool busy;
  final ValueChanged<BulkSearchPackage> onPurchase;

  const _PackageGrid({
    required this.packages,
    required this.busy,
    required this.onPurchase,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final columns = c.maxWidth >= 960 ? 3 : (c.maxWidth >= 620 ? 2 : 1);
      final spacing = 14.0;
      final width = (c.maxWidth - spacing * (columns - 1)) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final package in packages)
            SizedBox(
              width: width,
              child: _PackageCard(
                package: package,
                busy: busy,
                onPurchase: () => onPurchase(package),
              ),
            ),
        ],
      );
    },
  );
}

class _PackageCard extends StatelessWidget {
  final BulkSearchPackage package;
  final bool busy;
  final VoidCallback onPurchase;

  const _PackageCard({
    required this.package,
    required this.busy,
    required this.onPurchase,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: MusikaColors.card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: MusikaColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          package.name,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: MusikaColors.text,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          formatPeso(package.price),
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: MusikaColors.text,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'one-time · ${package.shortlistLimit} profiles',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            color: MusikaColors.muted,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          package.description,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12.5,
            height: 1.45,
            color: MusikaColors.muted,
          ),
        ),
        const SizedBox(height: 14),
        for (final feature in package.features)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 14,
                  color: MusikaColors.accent,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    feature,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      height: 1.4,
                      color: MusikaColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: busy ? null : onPurchase,
            child: Text(busy ? 'Please wait…' : 'Purchase Package'),
          ),
        ),
      ],
    ),
  );
}

class _PurchaseRow extends StatelessWidget {
  final BulkSearchPurchase purchase;
  final bool busy;
  final VoidCallback onStart;

  const _PurchaseRow({
    required this.purchase,
    required this.busy,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final pending = purchase.status == 'pending_payment';
    final statusColor = purchase.isPaid
        ? MusikaColors.accent
        : pending
        ? const Color(0xFFF5C26B)
        : MusikaColors.muted2;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MusikaColors.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MusikaColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${purchase.packageName} · ${formatPeso(purchase.price)}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: MusikaColors.text,
                    ),
                  ),
                  _Badge(
                    text: purchase.status.replaceAll('_', ' ').toUpperCase(),
                    color: statusColor,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                pending
                    ? 'Reference ${purchase.transaction?.paymentReference ?? '—'} · '
                        'waiting for admin payment verification'
                    : purchase.canStart
                    ? 'Paid · ${purchase.shortlistLimit} shortlist slots available'
                    : 'Paid · search already started',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  height: 1.4,
                  color: MusikaColors.muted,
                ),
              ),
            ],
          );
          final action = purchase.canStart
              ? OutlinedButton(
                  onPressed: busy ? null : onStart,
                  child: const Text('Start search'),
                )
              : purchase.sessionId != null && purchase.sessionId!.isNotEmpty
              ? OutlinedButton(
                  onPressed: () => context.go(
                    '/bulk-search/sessions/${purchase.sessionId}',
                  ),
                  child: const Text('Open search'),
                )
              : null;
          if (action == null) return copy;
          if (c.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [copy, const SizedBox(height: 10), action],
            );
          }
          return Row(
            children: [
              Expanded(child: copy),
              const SizedBox(width: 12),
              action,
            ],
          );
        },
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  final BulkSearchSessionSummary session;
  const _SessionRow({required this.session});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: MusikaColors.panel,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: MusikaColors.border),
    ),
    child: Row(
      children: [
        const Icon(Icons.manage_search, color: MusikaColors.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                session.title,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: MusikaColors.text,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${session.packageName} · ${session.shortlistCount}/${session.shortlistLimit} shortlisted · '
                '${session.invitationAccepted} accepted invitation'
                '${session.invitationAccepted == 1 ? '' : 's'} · '
                '${formatDateShort(session.createdAt)}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  height: 1.45,
                  color: MusikaColors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          onPressed: () => context.go('/bulk-search/sessions/${session.id}'),
          child: const Text('Open'),
        ),
      ],
    ),
  );
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: MusikaColors.bgSoft,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: MusikaColors.border),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 9,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    ),
  );
}

class _EmptyCard extends StatelessWidget {
  final String title;
  final String hint;
  const _EmptyCard({required this.title, required this.hint});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: MusikaColors.panel,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: MusikaColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: MusikaColors.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          hint,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            height: 1.45,
            color: MusikaColors.muted,
          ),
        ),
      ],
    ),
  );
}

class _OrderDialog extends StatelessWidget {
  final BulkSearchPackage package;
  const _OrderDialog({required this.package});

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: MusikaColors.panel,
    title: Text('Order summary · ${package.name}'),
    content: SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'One-time purchase. This is not a monthly subscription.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.45,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 14),
          _SummaryRow('Package price', formatPeso(package.price)),
          _SummaryRow('Shortlist limit', '${package.shortlistLimit} profiles'),
          _SummaryRow('Billing', 'One-time'),
          const SizedBox(height: 10),
          for (final feature in package.features)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                '• $feature',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  height: 1.4,
                  color: MusikaColors.text,
                ),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      ElevatedButton(
        onPressed: () => Navigator.pop(context, true),
        child: const Text('Create order'),
      ),
    ],
  );
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: MusikaColors.muted,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: MusikaColors.text,
          ),
        ),
      ],
    ),
  );
}

class _PaymentPendingDialog extends StatelessWidget {
  final BulkSearchPurchase purchase;
  const _PaymentPendingDialog({required this.purchase});

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: MusikaColors.panel,
    title: const Text('Payment pending verification'),
    content: SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This prototype has no online payment gateway. Your order was '
            'created, but the package is not active until an administrator '
            'verifies the real payment.',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              height: 1.5,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 14),
          _SummaryRow('Amount', formatPeso(purchase.price)),
          _SummaryRow(
            'Payment reference',
            purchase.transaction?.paymentReference ?? '—',
          ),
          _SummaryRow('Status', 'Pending payment'),
          const SizedBox(height: 10),
          const Text(
            'Keep the reference. An administrator will activate the search '
            'after confirmation.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              height: 1.45,
              color: MusikaColors.muted2,
            ),
          ),
        ],
      ),
    ),
    actions: [
      ElevatedButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Understood'),
      ),
    ],
  );
}

class _StartSearchDialog extends StatefulWidget {
  final BulkSearchPurchase purchase;
  const _StartSearchDialog({required this.purchase});

  @override
  State<_StartSearchDialog> createState() => _StartSearchDialogState();
}

class _StartSearchDialogState extends State<_StartSearchDialog> {
  final _title = TextEditingController(text: 'Bulk search');

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: MusikaColors.panel,
    title: const Text('Start a new bulk search'),
    content: SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('bulkSearchTitle'),
            controller: _title,
            decoration: const InputDecoration(
              labelText: 'Search title',
              hintText: 'e.g. Butuan concert band search',
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Package: ${widget.purchase.packageName} · '
            '${widget.purchase.shortlistLimit} shortlist slots.',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              color: MusikaColors.muted,
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      ElevatedButton(
        onPressed: () => Navigator.pop(context, _title.text.trim()),
        child: const Text('Start search'),
      ),
    ],
  );
}
