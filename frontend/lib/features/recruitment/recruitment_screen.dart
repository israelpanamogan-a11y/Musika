// ignore_for_file: deprecated_member_use
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';

class RecruitmentScreen extends ConsumerStatefulWidget {
  const RecruitmentScreen({super.key});

  @override
  ConsumerState<RecruitmentScreen> createState() => _RecruitmentScreenState();
}

class _RecruitmentScreenState extends ConsumerState<RecruitmentScreen> {
  bool _loading = true;
  String? _error;
  String _role = '';
  List<RecruitmentPlacement> _placements = [];
  RecruitmentSummary? _summary;
  List<RecruitmentClient> _clients = [];
  List<Musician> _musicians = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await ref.read(authProvider.future);
      } catch (_) {
        // The screen can still show its error state below.
      }
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final user = ref.read(authProvider).valueOrNull?.user;
    if (user == null) return;
    setState(() {
      _loading = true;
      _error = null;
      _role = user.role;
    });
    try {
      final dio = ref.read(dioProvider);
      final results = await Future.wait([
        dio.get('/recruitment/placements/mine'),
        if (user.role == 'recruiter') dio.get('/recruitment/summary'),
        if (user.role == 'recruiter') dio.get('/recruitment/clients'),
        if (user.role == 'recruiter')
          dio.get('/musicians', queryParameters: {'limit': 50}),
      ]);
      var i = 0;
      final page = pageFrom(
        results[i++].data as Map<String, dynamic>,
        RecruitmentPlacement.fromJson,
      );
      RecruitmentSummary? summary;
      List<RecruitmentClient> clients = [];
      List<Musician> musicians = [];
      if (user.role == 'recruiter') {
        summary = RecruitmentSummary.fromJson(
          results[i++].data as Map<String, dynamic>,
        );
        clients = ((results[i++].data as List?) ?? [])
            .map((e) => RecruitmentClient.fromJson(e as Map<String, dynamic>))
            .toList();
        musicians = pageFrom(
          results[i++].data as Map<String, dynamic>,
          Musician.fromJson,
        ).items;
      }
      if (!mounted) return;
      setState(() {
        _placements = page.items;
        _summary = summary;
        _clients = clients;
        _musicians = musicians;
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

  Future<void> _act(
    RecruitmentPlacement placement,
    String action, {
    Map<String, dynamic>? body,
  }) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(dioProvider)
          .post('/recruitment/placements/${placement.id}/$action', data: body);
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

  Future<void> _newPlacement() async {
    if (_clients.isEmpty || _musicians.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'A hiring client and a musician are needed before creating a placement.',
          ),
        ),
      );
      return;
    }
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _NewPlacementDialog(
        clients: _clients,
        musicians: _musicians,
      ),
    );
    if (result == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(dioProvider).post('/recruitment/placements', data: result);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Placement request sent. The ₱175 fee is pending.'),
          ),
        );
      }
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

  @override
  Widget build(BuildContext context) {
    final role = _role.isEmpty
        ? ref.watch(authProvider).valueOrNull?.user?.role ?? ''
        : _role;
    final title = switch (role) {
      'recruiter' => 'Recruitment placements',
      'musician' => 'Recruitment offers',
      _ => 'Hiring confirmations',
    };
    final subtitle = switch (role) {
      'recruiter' =>
        'Connect a musician with a hiring client. The ₱175 success fee is recorded only after a verified successful placement.',
      'musician' =>
        'Review placement offers from recruiters. Your agreed compensation is always paid in full.',
      _ =>
        'Confirm the musicians your recruiter selected. The ₱175 fee is assigned to the agreed payer.',
    };

    return pagePadding(
      maxWidth: 1100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHead(
            eyebrow: 'Recruitment',
            title: title,
            subtitle: subtitle,
            titleSize: 42,
            padding: const EdgeInsets.only(bottom: 22),
            action: role == 'recruiter'
                ? ElevatedButton.icon(
                    onPressed: _busy ? null : _newPlacement,
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('New placement'),
                  )
                : null,
          ),
          if (_loading)
            const LoadingView(label: 'Loading placements…')
          else if (_error != null)
            ErrorView(message: _error!, onRetry: _load)
          else ...[
            if (role == 'recruiter' && _summary != null) ...[
              _FeeSummary(summary: _summary!),
              const SizedBox(height: 20),
            ],
            if (role == 'recruiter' && _clients.isEmpty) ...[
              const _Notice(
                text:
                    'No hiring-client accounts are available yet. A venue/client account is needed to confirm a placement.',
              ),
              const SizedBox(height: 16),
            ],
            if (_placements.isEmpty)
              EmptyView(
                title: role == 'recruiter'
                    ? 'No placements yet'
                    : 'Nothing waiting',
                hint: role == 'recruiter'
                    ? 'Create a placement to start the confirmed hiring workflow.'
                    : 'New recruitment activity will appear here.',
              )
            else
              for (final p in _placements)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _PlacementCard(
                    placement: p,
                    role: role,
                    busy: _busy,
                    onAccept: () => _act(p, 'accept'),
                    onDecline: () => _act(p, 'decline'),
                    onConfirm: () => _act(p, 'confirm'),
                    onComplete: () => _act(p, 'complete'),
                    onCancel: () => _act(p, 'cancel'),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _FeeSummary extends StatelessWidget {
  final RecruitmentSummary summary;
  const _FeeSummary({required this.summary});

  @override
  Widget build(BuildContext context) {
    final tiles = [
      ('Total requests', '${summary.totalRequests}'),
      ('Musicians discovered', '${summary.musiciansDiscovered}'),
      ('Shortlisted', '${summary.shortlistedMusicians}'),
      ('Successful', '${summary.successfulPlacements}'),
      ('Pending', '${summary.pendingPlacements}'),
      ('Total fees', formatPeso(summary.totalFees)),
      ('Pending fees', formatPeso(summary.pendingFees)),
      ('Paid fees', formatPeso(summary.paidFees)),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MusikaColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MusikaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recruitment success fees',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: MusikaColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '₱175 per verified successful musician placement. '
            '${formatPeso(summary.totalFees)} total · ${formatPeso(summary.pendingFees)} pending · ${formatPeso(summary.paidFees)} paid.',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.45,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) {
              final columns = c.maxWidth >= 760 ? 4 : (c.maxWidth >= 420 ? 2 : 1);
              final spacing = 10.0;
              final width = (c.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final t in tiles)
                    SizedBox(
                      width: width,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: MusikaColors.bgSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: MusikaColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.$2,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: MusikaColors.text,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              t.$1,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10.5,
                                color: MusikaColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PlacementCard extends StatelessWidget {
  final RecruitmentPlacement placement;
  final String role;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onConfirm;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  const _PlacementCard({
    required this.placement,
    required this.role,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
    required this.onConfirm,
    required this.onComplete,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final p = placement;
    final responsible = p.feePayer == 'client' ? 'Hiring client' : 'Recruiter';
    final actions = <Widget>[
      if (role == 'musician' && p.status == 'pending_musician') ...[
        ElevatedButton(onPressed: busy ? null : onAccept, child: const Text('Accept')),
        DangerButton(onPressed: busy ? null : onDecline, label: 'Decline'),
      ],
      if (role == 'client' && p.status == 'pending_client')
        ElevatedButton(onPressed: busy ? null : onConfirm, child: const Text('Confirm hiring')),
      if (role == 'recruiter' && p.status == 'confirmed')
        ElevatedButton(
          onPressed: busy ? null : onComplete,
          child: const Text('Mark successful'),
        ),
      if (role == 'recruiter' &&
          {'pending_musician', 'pending_client', 'confirmed'}.contains(p.status))
        OutlinedButton(onPressed: busy ? null : onCancel, child: const Text('Cancel')),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MusikaColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MusikaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                p.projectName,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: MusikaColors.text,
                ),
              ),
              _StatusPill(label: p.status, color: _statusColor(p.status)),
              _StatusPill(
                label: 'Fee ${p.paymentStatus}',
                color: p.paymentStatus == 'paid'
                    ? const Color(0xFF5CF0BC)
                    : const Color(0xFFF5C26B),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            [
              if (p.roleNeeded.isNotEmpty) p.roleNeeded,
              if (p.location.isNotEmpty) p.location,
              if (p.performanceDate != null) p.performanceDate!,
            ].join(' · '),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _Fact('Musician', p.musicianName ?? 'Musician'),
              _Fact('Hiring client', p.clientName ?? 'Client'),
              _Fact('Recruiter', p.recruiterName ?? 'Recruiter'),
              _Fact('Compensation', formatPeso(p.compensation)),
              _Fact('Success fee', formatPeso(p.feeAmount)),
              _Fact('Fee payer', responsible),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Recruitment Success Fee total: ${formatPeso(p.feeAmount)} · '
            'payable by $responsible · payment ${p.paymentStatus}',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: MusikaColors.muted2,
            ),
          ),
          if (p.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              p.description,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                height: 1.5,
                color: MusikaColors.muted,
              ),
            ),
          ],
          if (p.feeTransaction != null) ...[
            const SizedBox(height: 10),
            Text(
              'Fee transaction: ${p.feeTransaction!.status} · '
              '${p.feeTransaction!.providerReference ?? 'No reference yet'}',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                color: MusikaColors.muted2,
              ),
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: actions),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  final String label;
  final String value;
  const _Fact(this.label, this.value);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 10.5,
          color: MusikaColors.muted,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        value,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: MusikaColors.text,
        ),
      ),
    ],
  );
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Text(
      label.replaceAll('_', ' ').toUpperCase(),
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 9,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    ),
  );
}

Color _statusColor(String status) => switch (status) {
      'successful' => const Color(0xFF5CF0BC),
      'confirmed' => MusikaColors.accent,
      'pending_verification' => const Color(0xFFF5C26B),
      'disputed' => const Color(0xFFFF9296),
      'declined' || 'cancelled' => const Color(0xFFFF9296),
      _ => MusikaColors.muted2,
    };

class _Notice extends StatelessWidget {
  final String text;
  const _Notice({required this.text});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: MusikaColors.bgSoft,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: MusikaColors.border),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        height: 1.45,
        color: MusikaColors.muted,
      ),
    ),
  );
}

class _NewPlacementDialog extends StatefulWidget {
  final List<RecruitmentClient> clients;
  final List<Musician> musicians;
  const _NewPlacementDialog({required this.clients, required this.musicians});

  @override
  State<_NewPlacementDialog> createState() => _NewPlacementDialogState();
}

class _NewPlacementDialogState extends State<_NewPlacementDialog> {
  final _form = GlobalKey<FormState>();
  final _project = TextEditingController();
  final _role = TextEditingController();
  final _location = TextEditingController();
  final _date = TextEditingController();
  final _compensation = TextEditingController();
  final _description = TextEditingController();
  final _requirements = TextEditingController();
  final _message = TextEditingController();
  String? _clientId;
  String? _musicianId;
  String _feePayer = 'recruiter';

  @override
  void dispose() {
    _project.dispose();
    _role.dispose();
    _location.dispose();
    _date.dispose();
    _compensation.dispose();
    _description.dispose();
    _requirements.dispose();
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: MusikaColors.panel,
      title: const Text('New recruitment placement'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _clientId,
                  decoration: const InputDecoration(labelText: 'Hiring client'),
                  items: [
                    for (final c in widget.clients)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setState(() => _clientId = v),
                  validator: (v) => v == null ? 'Choose a hiring client' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _musicianId,
                  decoration: const InputDecoration(labelText: 'Musician'),
                  items: [
                    for (final m in widget.musicians)
                      DropdownMenuItem(value: m.id, child: Text(m.name)),
                  ],
                  onChanged: (v) => setState(() => _musicianId = v),
                  validator: (v) => v == null ? 'Choose a musician' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _project,
                  decoration: const InputDecoration(labelText: 'Project or event name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _role,
                  decoration: const InputDecoration(labelText: 'Required musical role'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _location,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _date,
                  decoration: const InputDecoration(
                    labelText: 'Performance date',
                    hintText: 'YYYY-MM-DD',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _compensation,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Musician compensation',
                    prefixText: '₱',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _requirements,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Additional requirements'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _message,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Invitation message'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _feePayer,
                  decoration: const InputDecoration(labelText: '₱175 fee payer'),
                  items: const [
                    DropdownMenuItem(value: 'recruiter', child: Text('Recruiter')),
                    DropdownMenuItem(value: 'client', child: Text('Hiring client')),
                  ],
                  onChanged: (v) => setState(() => _feePayer = v ?? 'recruiter'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Recruitment Success Fee: ₱175 per verified successful placement. '
                  '1 = ₱175 · 2 = ₱350 · 5 = ₱875 · 10 = ₱1,750. '
                  'It is charged once per placement and is never deducted from the musician.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    height: 1.45,
                    color: MusikaColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!(_form.currentState?.validate() ?? false)) return;
            Navigator.pop(context, {
              'client_id': _clientId,
              'musician_id': _musicianId,
              'project_name': _project.text.trim(),
              'description': _description.text.trim(),
              'role_needed': _role.text.trim(),
              'location': _location.text.trim(),
              'performance_date':
                  _date.text.trim().isEmpty ? null : _date.text.trim(),
              'compensation':
                  _compensation.text.trim().isEmpty ? null : _compensation.text.trim(),
              'requirements': _requirements.text.trim(),
              'message': _message.text.trim(),
              'fee_payer': _feePayer,
            });
          },
          child: const Text('Create placement'),
        ),
      ],
    );
  }
}
