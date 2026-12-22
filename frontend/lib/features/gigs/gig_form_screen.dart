/// Post a gig — and edit one you already posted. Client/venue accounts only.
library;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/config/pricing_config.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';
import '../../core/widgets/pricing_widgets.dart';

class GigFormScreen extends ConsumerStatefulWidget {
  final String? gigId;
  const GigFormScreen({super.key, this.gigId});
  @override
  ConsumerState<GigFormScreen> createState() => _GigFormScreenState();
}

class _GigFormScreenState extends ConsumerState<GigFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _genre = TextEditingController();
  final _location = TextEditingController();
  final _date = TextEditingController();
  final _budget = TextEditingController();
  final _desc = TextEditingController();
  bool _busy = false;
  String? _error;
  bool _loaded = false;
  VenueMembership? _membership;

  bool get _isEdit => widget.gigId != null;
  bool get _passActive => _membership?.active == true;
  bool get _feeEnabled => _membership?.bookingFeeEnabled == true;
  double get _feePercent =>
      _feeEnabled ? (_membership?.bookingFeeRate ?? 0) : 0;
  bool get _limitReached =>
      !_isEdit &&
      _membership != null &&
      !_passActive &&
      (_membership!.postingsRemaining ?? 1) <= 0;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _fetch();
    } else {
      _loaded = true;
    }
    _loadMembership();
  }

  Future<void> _loadMembership() async {
    final user = ref.read(authProvider).valueOrNull?.user;
    if (user?.role != 'client') return;
    try {
      final res = await ref.read(dioProvider).get('/membership/venue');
      if (!mounted) return;
      setState(() {
        _membership = VenueMembership.fromJson(
          res.data as Map<String, dynamic>,
        );
      });
    } on DioException {
      // The server still enforces the allowance if this lookup fails.
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _genre.dispose();
    _location.dispose();
    _date.dispose();
    _budget.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    try {
      final res = await ref.read(dioProvider).get('/gigs/${widget.gigId}');
      final g = Gig.fromJson(res.data as Map<String, dynamic>);
      _title.text = g.title;
      _genre.text = g.genreNeeded;
      _location.text = g.location;
      _date.text = g.date ?? '';
      _budget.text = g.budget.toStringAsFixed(g.budget % 1 == 0 ? 0 : 2);
      _desc.text = g.description;
      setState(() => _loaded = true);
    } on DioException catch (e) {
      setState(() {
        _error = parseDioError(e).message;
        _loaded = true;
      });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (picked != null) {
      _date.text =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final payload = {
      'title': _title.text.trim(),
      'genre_needed': _genre.text.trim(),
      'location': _location.text.trim(),
      'date': _date.text.trim().isEmpty ? null : _date.text.trim(),
      'budget': _budget.text.trim(),
      'description': _desc.text.trim(),
    };
    try {
      final dio = ref.read(dioProvider);
      if (_isEdit) {
        await dio.put('/gigs/${widget.gigId}', data: payload);
        if (mounted) context.go('/gigs/${widget.gigId}');
      } else {
        final res = await dio.post('/gigs', data: payload);
        final gig = Gig.fromJson(res.data as Map<String, dynamic>);
        if (mounted) context.go('/gigs/${gig.id}');
      }
    } on DioException catch (e) {
      setState(() => _error = parseDioError(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _cancel() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(_isEdit ? '/gigs/${widget.gigId}' : '/gigs/mine');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const LoadingView();

    return pagePadding(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHead(
            eyebrow: _isEdit ? 'Edit gig' : 'New gig',
            title: _isEdit ? 'Edit your gig' : 'Post a gig',
            subtitle: 'Tell musicians what you need. Budget in ₱.',
            padding: const EdgeInsets.only(bottom: 24),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.5,
                          color: Color(0xFFFF9296),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (!_isEdit && _membership != null && !_passActive) ...[
                      _PostingAllowanceNote(
                        membership: _membership!,
                        onUpgrade: () => context.go('/dashboard'),
                      ),
                      const SizedBox(height: 18),
                    ],
                    if (_isEdit && _passActive) ...[
                      Text(
                        'Founding Venue Pass: unlimited postings. Booking fees follow '
                        'the active monetization phase.',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          height: 1.45,
                          color: MusikaColors.muted,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    _FormField(
                      label: 'Title',
                      required: true,
                      child: TextFormField(
                        key: const Key('gigTitle'),
                        controller: _title,
                        decoration: const InputDecoration(hintText: 'Friday Night Acoustic Set'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required' : null,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _FormField(
                      label: 'Description',
                      child: TextFormField(
                        controller: _desc,
                        maxLines: 4,
                        minLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Cozy acoustic night for 60 guests. Two 45-minute sets, original songs welcome.',
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, c) {
                        final location = _FormField(
                          label: 'Location',
                          required: true,
                          child: TextFormField(
                            controller: _location,
                            decoration: const InputDecoration(hintText: 'Manila'),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Location is required' : null,
                          ),
                        );
                        final genre = _FormField(
                          label: 'Genre',
                          child: TextFormField(
                            controller: _genre,
                            decoration: const InputDecoration(hintText: 'Genre needed (e.g., Acoustic, Band)'),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Genre is required' : null,
                          ),
                        );
                        if (c.maxWidth < 520) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [location, const SizedBox(height: 18), genre],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: location),
                            const SizedBox(width: 16),
                            Expanded(child: genre),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, c) {
                        final budget = _FormField(
                          label: 'Budget (₱)',
                          required: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextFormField(
                                controller: _budget,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(hintText: '3500', prefixText: '₱'),
                                validator: (v) =>
                                    (v == null || double.tryParse(v.replaceAll(',', '')) == null || double.parse(v.replaceAll(',', '')) < 0)
                                        ? 'Enter a valid budget'
                                        : null,
                              ),
                              const SizedBox(height: 7),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _budget,
                                builder: (context, value, _) {
                                  final parsed = double.tryParse(value.text.replaceAll(',', '').trim());
                                  final fee = parsed == null || parsed < 0
                                      ? null
                                      : bookingFee(parsed, percent: _feePercent);
                                  final percent = _feePercent % 1 == 0
                                      ? _feePercent.toStringAsFixed(0)
                                      : _feePercent.toStringAsFixed(1);
                                  return Text(
                                    !_feeEnabled
                                        ? 'No booking fee in the current phase '
                                            '(paid by the venue when Phase 3 starts).'
                                        : fee == null
                                            ? 'Estimated Musika booking fee ($percent%): ₱— '
                                                '(paid by the venue, on top)'
                                            : 'Estimated Musika booking fee ($percent%): '
                                                '${formatPeso(fee)} (paid by the venue, on top)',
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 11.5,
                                      height: 1.4,
                                      color: MusikaColors.muted,
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 6),
                              const AcademicPriceNotice(compact: true),
                            ],
                          ),
                        );
                        final date = _FormField(
                          label: 'Date (YYYY-MM-DD)',
                          child: TextFormField(
                            controller: _date,
                            readOnly: true,
                            decoration: const InputDecoration(
                              hintText: '2026-11-20',
                              suffixIcon: Icon(Icons.calendar_today, size: 17, color: MusikaColors.muted),
                            ),
                            onTap: _pickDate,
                          ),
                        );
                        if (c.maxWidth < 520) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [budget, const SizedBox(height: 18), date],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: budget),
                            const SizedBox(width: 16),
                            Expanded(child: date),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton(
                          key: const Key('gigSubmit'),
                          onPressed: _busy || _limitReached ? null : _submit,
                          child: Text(
                            _limitReached
                                ? 'Free posting limit reached'
                                : _busy
                                    ? 'Saving...'
                                    : (_isEdit ? 'Save changes' : 'Post gig'),
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _busy ? null : _cancel,
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Free-tier posting usage, with the upgrade action when the allowance is out.
class _PostingAllowanceNote extends StatelessWidget {
  final VenueMembership membership;
  final VoidCallback onUpgrade;

  const _PostingAllowanceNote({
    required this.membership,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    final limit = membership.monthlyPostingLimit ?? 2;
    final used = membership.postingsUsed;
    final out = (membership.postingsRemaining ?? 1) <= 0;
    final resets = membership.freePostingsResetAt == null
        ? null
        : formatDateShort(membership.freePostingsResetAt);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: out
            ? const Color(0xFFFF9296).withValues(alpha: 0.08)
            : MusikaColors.bgSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: out
              ? const Color(0xFFFF9296).withValues(alpha: 0.35)
              : MusikaColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            out
                ? 'Free posting limit reached — $used of $limit used this month.'
                : 'Free Venue Account — $used of $limit standard postings used this month.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.4,
              color: out ? const Color(0xFFFF9296) : MusikaColors.text,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            out
                ? 'Activate the Founding Venue Pass for unlimited postings.'
                : 'Free accounts get 2 standard postings a month; the pass is unlimited. '
                    '${membership.bookingFeeEnabled ? 'Phase 3 booking fee: ${membership.bookingFeeRate.toStringAsFixed(membership.bookingFeeRate % 1 == 0 ? 0 : 1)}% on confirmed bookings.' : 'No booking fee in the current phase.'}'
                    '${resets == null ? '' : ' The free allowance resets on $resets.'}',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              height: 1.45,
              color: MusikaColors.muted,
            ),
          ),
          if (out) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: onUpgrade,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Open dashboard to activate →'),
            ),
          ],
        ],
      ),
    );
  }
}

/// A label above the input, as in the reference — with the required marker
/// on the label rather than inside the field.
class _FormField extends StatelessWidget {
  final String label;
  final bool required;
  final Widget child;
  const _FormField({required this.label, required this.child, this.required = false});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text.rich(
            TextSpan(
              text: label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: MusikaColors.muted,
              ),
              children: [
                if (required)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: MusikaColors.accent, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      );
}