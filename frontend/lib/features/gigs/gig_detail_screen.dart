/// One gig: the facts, the story, who posted it — and, depending on who is
/// looking, the application form, the applicant list, or the review action.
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

class GigDetailScreen extends ConsumerStatefulWidget {
  final String gigId;
  const GigDetailScreen({super.key, required this.gigId});
  @override
  ConsumerState<GigDetailScreen> createState() => _GigDetailScreenState();
}

class _GigDetailScreenState extends ConsumerState<GigDetailScreen> {
  final _msg = TextEditingController();
  final _demo = TextEditingController();
  String? _profileDemo;
  bool _demoTouched = false;
  bool _applying = false;
  String? _applyMsg;
  bool _applyOk = false;
  Future<Gig>? _gigFuture;
  Future<List<GigApplication>>? _appsFuture;

  @override
  void initState() {
    super.initState();
    _load();
    _loadProfileDemo();
  }

  @override
  void dispose() {
    _msg.dispose();
    _demo.dispose();
    super.dispose();
  }

  void _load() {
    final dio = ref.read(dioProvider);
    final user = ref.read(authProvider).valueOrNull?.user;
    setState(() {
      _appsFuture = null;
      _gigFuture = dio.get('/gigs/${widget.gigId}').then((r) {
        final g = Gig.fromJson(r.data as Map<String, dynamic>);
        // The venue's page lists its applicants straight away, so the second
        // request goes out as soon as the gig says whose it is.
        if (user != null && g.clientId == user.id) {
          _appsFuture = dio
              .get(
                '/gigs/${widget.gigId}/applications',
                queryParameters: {'limit': 50},
              )
              .then(
                (a) => pageFrom(
                  a.data as Map<String, dynamic>,
                  GigApplication.fromJson,
                ).items,
              );
        }
        return g;
      });
    });
  }

  void _loadApps() {
    final dio = ref.read(dioProvider);
    setState(() {
      _appsFuture = dio
          .get(
            '/gigs/${widget.gigId}/applications',
            queryParameters: {'limit': 50},
          )
          .then(
            (r) => pageFrom(
              r.data as Map<String, dynamic>,
              GigApplication.fromJson,
            ).items,
          );
    });
  }

  /// Reuse the musician's profile demo instead of asking for it again.
  Future<void> _loadProfileDemo() async {
    final user = ref.read(authProvider).valueOrNull?.user;
    if (user?.role != 'musician') return;
    try {
      final res = await ref.read(dioProvider).get('/profile/me');
      final demo = (res.data as Map<String, dynamic>)['demo_link']
          ?.toString()
          .trim();
      if (!mounted || demo == null || demo.isEmpty) return;
      setState(() {
        _profileDemo = demo;
        if (!_demoTouched && _demo.text.trim().isEmpty) {
          _demo.text = demo;
        }
      });
    } on DioException {
      // Applying still works without a profile demo.
    }
  }

  Future<void> _apply() async {
    setState(() {
      _applying = true;
      _applyMsg = null;
    });
    try {
      final demo = _demo.text.trim().isNotEmpty
          ? _demo.text.trim()
          : (_demoTouched ? null : _profileDemo);
      await ref
          .read(dioProvider)
          .post(
            '/gigs/${widget.gigId}/applications',
            data: {'message': _msg.text.trim(), 'demo_link': demo},
          );
      setState(() {
        _applyOk = true;
        _applyMsg = 'Application sent — see "My applications" for status.';
      });
      _load();
    } on DioException catch (e) {
      setState(() {
        _applyOk = false;
        _applyMsg = parseDioError(e).message;
      });
    } finally {
      if (mounted) {
        setState(() => _applying = false);
      }
    }
  }

  Future<void> _act(String action, String appId) async {
    final dio = ref.read(dioProvider);
    try {
      await dio.post('/applications/$appId/$action');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action == 'accept'
                  ? 'Accepted — gig is now booked.'
                  : 'Rejected.',
            ),
          ),
        );
      }
      _load();
      _loadApps();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(parseDioError(e).message)));
      }
    }
  }

  Future<void> _complete() async {
    try {
      await ref.read(dioProvider).post('/gigs/${widget.gigId}/complete');
      _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(parseDioError(e).message)));
      }
    }
  }

  Future<void> _cancel() async {
    try {
      await ref.read(dioProvider).post('/gigs/${widget.gigId}/cancel');
      _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(parseDioError(e).message)));
      }
    }
  }

  /// The applicant list a venue sees under the facts: who applied, what they
  /// wrote, and the accept/reject decision while the gig is open.
  Widget _applicants(Gig g) {
    return FutureBuilder<List<GigApplication>>(
      future: _appsFuture,
      builder: (context, s) {
        if (s.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LoadingView(label: 'Loading applicants...'),
          );
        }
        if (s.hasError) {
          return ErrorView(
            message: s.error is DioException
                ? parseDioError(s.error! as DioException).message
                : 'Failed to load applicants.',
            onRetry: _loadApps,
          );
        }
        final list = s.data ?? [];
        final waiting = list.where((a) => a.status == 'pending').length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Expanded(
                  child: Text(
                    'Applicants',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: MusikaColors.text,
                    ),
                  ),
                ),
                if (waiting > 0)
                  Text(
                    '$waiting waiting',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: MusikaColors.accent,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              const EmptyView(
                title: 'No applicants yet',
                hint: 'Musicians will appear here once they apply.',
              )
            else
              for (final a in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _ApplicantCard(
                    application: a,
                    gig: g,
                    onAccept: () => _act('accept', a.id),
                    onReject: () => _act('reject', a.id),
                  ),
                ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    return pagePadding(
      child: FutureBuilder<Gig>(
        future: _gigFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const LoadingView(label: 'Loading gig...');
          }
          if (snap.hasError || !snap.hasData) {
            return ErrorView(
              message: snap.error is DioException
                  ? parseDioError(snap.error! as DioException).message
                  : 'Gig not found.',
              onRetry: _load,
            );
          }
          final g = snap.data!;
          final isOwner = user != null && g.clientId == user.id;
          final feeRate = g.bookingFeeRate ?? 0;
          final feeEnabled = feeRate > 0 || (g.bookingFee ?? 0) > 0;
          final feePercent = feeRate % 1 == 0
              ? feeRate.toStringAsFixed(0)
              : feeRate.toStringAsFixed(1);
          final feeAmount = (g.bookingFee ??
                  bookingFee(g.budget, percent: feeRate))
              .toDouble();
          final venueAmount =
              (g.venueTotal ?? (g.budget + feeAmount)).toDouble();
          final musicianAmount = (g.musicianReceives ?? g.budget).toDouble();

          // The venue's page lists its applicants straight away, like the
          // reference. The request goes out once the signed-in user is known.
          if (isOwner && _appsFuture == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _appsFuture == null) _loadApps();
            });
          }

          final facts = <Widget>[
            _Fact(label: 'Budget', value: formatPeso(g.budget)),
            _Fact(
              label: feeEnabled
                  ? 'Booking fee ($feePercent%, venue)'
                  : 'Booking fee (not active)',
              value: formatPeso(feeAmount),
            ),
            if (isOwner)
              _Fact(
                label: 'Status',
                child: StatusChip(status: g.status),
              )
            else
              _Fact(label: 'Date', value: formatDayLabel(g.date)),
            if (isOwner)
              _Fact(label: 'Applicants', value: '${g.applicantCount}')
            else
              _Fact(
                label: 'Genre',
                value: g.genreNeeded.isEmpty ? 'Any' : g.genreNeeded,
              ),
          ];

          final subtitle = isOwner
              ? [
                  if (g.location.isNotEmpty) g.location,
                  if (g.genreNeeded.isNotEmpty) g.genreNeeded,
                  if (g.date != null) formatDayLabel(g.date),
                ].join(' · ')
              : 'Posted by ${g.clientName ?? 'Organizer'} · '
                    '${g.location.isEmpty ? 'Metro Manila' : g.location}';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BackLink(
                label: isOwner ? 'Back to my gigs' : 'Back to all gigs',
                onTap: () => context.go(isOwner ? '/gigs/mine' : '/gigs'),
              ),
              const SizedBox(height: 6),
              PageHead(
                eyebrow: isOwner ? 'Your gig' : '${g.status} gig',
                title: g.title,
                subtitle: subtitle,
                padding: const EdgeInsets.only(bottom: 22),
                action: isOwner
                    ? Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          if (g.status == 'booked')
                            ElevatedButton(
                              onPressed: _complete,
                              child: const Text('Mark completed'),
                            ),
                          if (g.status == 'open')
                            OutlinedButton(
                              onPressed: () => context.go('/gigs/${g.id}/edit'),
                              child: const Text('Edit gig'),
                            ),
                          if (g.status == 'open' || g.status == 'booked')
                            DangerButton(
                              onPressed: _cancel,
                              label: 'Cancel gig',
                            ),
                        ],
                      )
                    : null,
              ),

              // ---- the facts card -------------------------------------
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LayoutBuilder(
                        builder: (context, c) {
                          final columns = c.maxWidth < 480 ? 1 : 3;
                          if (columns == 1) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (var i = 0; i < facts.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 16),
                                  facts[i],
                                ],
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < facts.length; i++)
                                Expanded(child: facts[i]),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      const AcademicPriceNotice(compact: true),
                      const SizedBox(height: 18),
                      _PaymentBreakdown(
                        status: g.status,
                        feePercent: feePercent,
                        feeEnabled: feeEnabled,
                        musicianFee: musicianAmount,
                        bookingFee: feeAmount,
                        venueTotal: venueAmount,
                        confirmed: g.bookingFeeConfirmed,
                      ),
                      if (g.description.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          g.description,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14.5,
                            height: 1.65,
                            color: MusikaColors.text,
                          ),
                        ),
                      ],
                      if (!isOwner) ...[
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            UserAvatar(
                              photoUrl: g.clientPhotoUrl,
                              name: g.clientName ?? 'Organizer',
                              radius: 20,
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Organizer',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    color: MusikaColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  g.clientName ?? 'Organizer',
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: MusikaColors.text,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // ---- owner: applicants ----------------------------------
              if (isOwner) ...[
                const SizedBox(height: 26),
                _applicants(g),
                const SizedBox(height: 10),
              ],

              // ---- musician: the application form ---------------------
              if (!isOwner &&
                  g.status == 'open' &&
                  user?.role == 'musician') ...[
                const SizedBox(height: 22),
                Card(
                  key: const Key('applyCard'),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Apply for this gig',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: MusikaColors.text,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _Label('Message (why you? availability?)'),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _msg,
                          key: const Key('applyMessage'),
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText:
                                'Tell the venue why you are the right fit.',
                          ),
                        ),
                        const SizedBox(height: 16),
                        _Label('Demo link (optional)'),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _demo,
                          key: const Key('applyDemo'),
                          onChanged: (_) => _demoTouched = true,
                          decoration: const InputDecoration(
                            hintText: 'https://youtube.com/@your-demo',
                          ),
                        ),
                        if (_profileDemo != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Prefilled from your profile. Change it only if this gig needs a different demo.',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11.5,
                              height: 1.4,
                              color: MusikaColors.muted,
                            ),
                          ),
                        ],
                        if (_applyMsg != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            _applyMsg!,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13.5,
                              color: _applyOk
                                  ? const Color(0xFF5CF0BC)
                                  : const Color(0xFFFF9296),
                            ),
                          ),
                          if (_applyOk)
                            TextButton(
                              onPressed: () => context.go('/applications/mine'),
                              child: const Text('Go to My applications →'),
                            ),
                        ],
                        const SizedBox(height: 16),
                        ElevatedButton(
                          key: const Key('applySubmit'),
                          onPressed: _applying ? null : _apply,
                          child: _applying
                              ? const Text('Sending...')
                              : const Text('Apply now'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // ---- signed out ------------------------------------------
              if (!isOwner && g.status == 'open' && user == null) ...[
                const SizedBox(height: 22),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Sign up as a musician to apply',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: MusikaColors.text,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => context.go('/signup'),
                          child: const Text('Sign up'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // ---- review ----------------------------------------------
              if (g.status == 'completed' && g.canReview) ...[
                const SizedBox(height: 18),
                if (g.hasReviewed)
                  const Text(
                    'You have already reviewed this gig.',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: Color(0xFF5CF0BC),
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  ElevatedButton(
                    onPressed: () => context.push('/gigs/${g.id}/review'),
                    child: const Text('Leave a review'),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// The full venue/musician split, so the fee is unambiguous before a booking.
class _PaymentBreakdown extends StatelessWidget {
  final String status;
  final String feePercent;
  final bool feeEnabled;
  final double musicianFee;
  final double bookingFee;
  final double venueTotal;
  final bool confirmed;

  const _PaymentBreakdown({
    required this.status,
    required this.feePercent,
    required this.feeEnabled,
    required this.musicianFee,
    required this.bookingFee,
    required this.venueTotal,
    required this.confirmed,
  });

  @override
  Widget build(BuildContext context) {
    final cancelled = status == 'cancelled';
    final badge = !feeEnabled
        ? 'No fee in this phase'
        : cancelled
            ? 'Refunded if cancelled'
            : confirmed
                ? 'Confirmed fee'
                : 'Estimated fee';

    return Container(
      key: const Key('paymentBreakdown'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MusikaColors.bgSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MusikaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Payment breakdown',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: MusikaColors.text,
                  ),
                ),
              ),
              Text(
                badge,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: MusikaColors.muted2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _BreakdownRow('Agreed musician fee', formatPeso(musicianFee)),
          _BreakdownRow(
            feeEnabled
                ? 'Booking fee ($feePercent%)'
                : 'Booking fee (not active in this phase)',
            formatPeso(bookingFee),
          ),
          _BreakdownRow(
            'Total payable by venue',
            formatPeso(venueTotal),
            strong: true,
          ),
          _BreakdownRow(
            'Musician receives',
            formatPeso(musicianFee),
            strong: true,
          ),
          const SizedBox(height: 10),
          Text(
            feeEnabled
                ? 'The venue pays the fee on top of the agreed fee. Musicians keep '
                    '100% of their compensation.'
                : 'No booking fee is charged in the current phase. The venue pays '
                    'only the agreed musician fee.',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              height: 1.45,
              color: MusikaColors.muted,
            ),
          ),
          if (cancelled && feeEnabled) ...[
            const SizedBox(height: 5),
            const Text(
              'This booking was cancelled, so the fee is refunded.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                height: 1.45,
                color: Color(0xFF5CF0BC),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const _BreakdownRow(this.label, this.value, {this.strong = false});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: strong ? 13 : 12.5,
              fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
              height: 1.4,
              color: strong ? MusikaColors.text : MusikaColors.muted,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: strong ? 14 : 13,
            fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
            color: MusikaColors.text,
          ),
        ),
      ],
    ),
  );
}

/// One fact from the reference's fact row: a quiet label above a loud value.
class _Fact extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? child;
  const _Fact({required this.label, this.value, this.child});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12.5,
          color: MusikaColors.muted,
        ),
      ),
      const SizedBox(height: 6),
      child ??
          Text(
            value ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: MusikaColors.text,
            ),
          ),
    ],
  );
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontFamily: 'Inter',
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
      color: MusikaColors.muted,
    ),
  );
}

/// The small "← Back to…" link above the title.
class _BackLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _BackLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      foregroundColor: MusikaColors.accent,
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.arrow_back, size: 15, color: MusikaColors.accent),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: MusikaColors.accent,
          ),
        ),
      ],
    ),
  );
}

/// One applicant: who they are, what they wrote, and the decision.
class _ApplicantCard extends StatelessWidget {
  final GigApplication application;
  final Gig gig;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _ApplicantCard({
    required this.application,
    required this.gig,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final a = application;
    final name = a.musicianName ?? 'Musician';
    final waiting = a.status == 'pending' && gig.status == 'open';
    final feeRate = gig.bookingFeeRate ?? 0;
    final feeEnabled = feeRate > 0 || (gig.bookingFee ?? 0) > 0;
    final feePercent = feeRate % 1 == 0
        ? feeRate.toStringAsFixed(0)
        : feeRate.toStringAsFixed(1);
    final feeAmount =
        gig.bookingFee ?? bookingFee(gig.budget, percent: feeRate);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MusikaColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MusikaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UserAvatar(name: name, radius: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: MusikaColors.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      a.createdAt == null
                          ? 'Applied for this gig'
                          : 'Applied ${formatDateShort(a.createdAt)}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        color: MusikaColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              StatusChip(status: a.status),
            ],
          ),
          if (a.message.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: MusikaColors.bgSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MusikaColors.border),
              ),
              child: Text(
                a.message,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  height: 1.5,
                  color: MusikaColors.text,
                ),
              ),
            ),
          ],
          if (waiting) ...[
            const SizedBox(height: 14),
            Text(
              feeEnabled
                  ? 'Booking fee if you accept: ${formatPeso(feeAmount)} '
                      '($feePercent%) — paid by the venue on top, never '
                      'deducted from your fee.'
                  : 'No booking fee in the current phase. You receive 100% of '
                      'the agreed gig budget.',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.45,
                color: MusikaColors.muted,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (waiting) ...[
                ElevatedButton(
                  onPressed: onAccept,
                  child: const Text('Accept'),
                ),
                DangerButton(onPressed: onReject, label: 'Reject'),
              ],
              OutlinedButton(
                onPressed: () => context.go('/musicians/${a.musicianId}'),
                child: const Text('View profile'),
              ),
              if (a.status == 'accepted' &&
                  gig.status == 'completed' &&
                  gig.canReview)
                OutlinedButton(
                  onPressed: () => context.push('/gigs/${gig.id}/review'),
                  child: const Text('Leave a review'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
