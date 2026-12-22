/// "My gigs" — the gigs a client/venue posted, and the tools to
/// manage them: see the applicants, accept or reject, mark complete, cancel,
/// or edit.
library;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/config/pricing_config.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/animated_results.dart';
import '../../core/widgets/filter_pill.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';

class MyGigsScreen extends ConsumerStatefulWidget {
  const MyGigsScreen({super.key});

  @override
  ConsumerState<MyGigsScreen> createState() => _MyGigsScreenState();
}

class _MyGigsScreenState extends ConsumerState<MyGigsScreen> {
  Future<MusikaPage<Gig>>? _future;

  /// Last page, used only to keep the filter counts stable while reloading.
  MusikaPage<Gig>? _lastPage;

  /// Which status to show. Null means all of them.
  String? _filter;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = ref.read(dioProvider).get(
        '/gigs',
        queryParameters: {
          'mine': true,
          'limit': 50,
          if (_filter != null) 'status': _filter,
        },
      ).then((r) => pageFrom(r.data as Map<String, dynamic>, Gig.fromJson));
    });
  }

  @override
  Widget build(BuildContext context) => pagePadding(
        maxWidth: 820,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHead(
              eyebrow: 'Your gigs',
              title: 'My gigs',
              subtitle: 'Every gig you posted, and everything waiting on it.',
              titleSize: 44,
              padding: const EdgeInsets.only(bottom: 26),
              action: ElevatedButton(
                onPressed: () => context.go('/gigs/new'),
                child: const Text('Post a gig'),
              ),
            ),
            // Counts come from the last page so the tabs can stay outside the
            // animated results and never move or dim.
            Builder(
              builder: (context) {
                final lastGigs = _lastPage?.items ?? const <Gig>[];
                final counts = <String, int>{
                  'open': 0,
                  'booked': 0,
                  'completed': 0,
                  'cancelled': 0,
                };
                for (final g in lastGigs) {
                  counts[g.status] = (counts[g.status] ?? 0) + 1;
                }

                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilterPill(
                      key: const Key('filter-all'),
                      label: 'All',
                      count: lastGigs.length,
                      selected: _filter == null,
                      onTap: () {
                        setState(() => _filter = null);
                        _reload();
                      },
                    ),
                    for (final status in const [
                      'open',
                      'booked',
                      'completed',
                      'cancelled',
                    ])
                      FilterPill(
                        key: Key('filter-$status'),
                        label: status[0].toUpperCase() + status.substring(1),
                        count: counts[status] ?? 0,
                        selected: _filter == status,
                        onTap: () {
                          setState(() => _filter = status);
                          _reload();
                        },
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),
            AnimatedResults<MusikaPage<Gig>>(
              future: _future,
              resultsKey: 'my-gigs|${_filter ?? 'all'}',
              loadingLabel: 'Loading your gigs…',
              isEmpty: (page) => page.items.isEmpty,
              onData: (page) => setState(() => _lastPage = page),
              errorBuilder: (context, error) => ErrorView(
                message: error is DioException
                    ? parseDioError(error).message
                    : 'Couldn\'t load your gigs.',
                onRetry: _reload,
              ),
              builder: (context, page) {
                final gigs = page.items;
                if (gigs.isEmpty) {
                  return EmptyView(
                    title: 'No gigs yet',
                    hint: 'Post a gig and musicians can apply to it.',
                    action: ElevatedButton(
                      onPressed: () => context.go('/gigs/new'),
                      child: const Text('Post a gig'),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < gigs.length; i++)
                      StaggeredReveal(
                        index: i,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _MyGigCard(gig: gigs[i]),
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

/// One gig of yours, with the actions you can take on it.
class _MyGigCard extends StatelessWidget {
  final Gig gig;
  const _MyGigCard({required this.gig});

  @override
  Widget build(BuildContext context) {
    final g = gig;
    final applicants = g.applicantCount == 1 ? 'applicant' : 'applicants';
    final feeRate = g.bookingFeeRate ?? 0;
    final feeEnabled = feeRate > 0 || (g.bookingFee ?? 0) > 0;
    final feePercent = feeRate % 1 == 0
        ? feeRate.toStringAsFixed(0)
        : feeRate.toStringAsFixed(1);
    final fee = g.bookingFee ?? bookingFee(g.budget, percent: feeRate);
    // One line of facts, the way the reference reads: place, money, people.
    final facts = [
      if (g.location.isNotEmpty) g.location,
      feeEnabled
          ? '${formatPeso(g.budget)} + ${formatPeso(fee)} ($feePercent%) fee'
          : '${formatPeso(g.budget)} · no booking fee',
      g.applicantCount == 0 ? 'No applicants yet' : '${g.applicantCount} $applicants waiting',
    ].join(' · ');

    final letter = g.title.isEmpty ? '?' : g.title.substring(0, 1).toUpperCase();

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              g.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            StatusChip(status: g.status),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          facts,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13.5,
            color: MusikaColors.muted,
          ),
        ),
      ],
    );

    final manage = OutlinedButton(
      onPressed: () => context.go('/gigs/${g.id}'),
      child: const Text('Manage gig'),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: MusikaColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MusikaColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final head = Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              UserAvatar(
                name: g.title,
                radius: 20,
                initials: letter,
              ),
              const SizedBox(width: 16),
              Expanded(child: details),
            ],
          );
          if (c.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [head, const SizedBox(height: 14), manage],
            );
          }
          return Row(
            children: [
              Expanded(child: head),
              const SizedBox(width: 14),
              manage,
            ],
          );
        },
      ),
    );
  }
}
