import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/animated_results.dart';
import '../../core/widgets/filter_pill.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';

class GigBoardScreen extends ConsumerStatefulWidget {
  const GigBoardScreen({super.key});

  @override
  ConsumerState<GigBoardScreen> createState() => _GigBoardScreenState();
}

class _GigBoardScreenState extends ConsumerState<GigBoardScreen> {
  final _q = TextEditingController();
  final _location = TextEditingController();
  String _genre = '';
  bool _openOnly = false;
  String _sort = 'date';
  int _offset = 0;
  static const _limit = 12;
  Future<MusikaPage<Gig>>? _future;

  static const _genres = [
    '',
    'Acoustic',
    'Band',
    'DJ',
    'EDM',
    'Hip-hop',
    'Jazz',
    'Pop',
    'Producer',
    'Vocalist',
  ];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _q.dispose();
    _location.dispose();
    super.dispose();
  }

  void _reload() {
    final dio = ref.read(dioProvider);
    final params = <String, dynamic>{'limit': _limit, 'offset': _offset, 'sort': _sort};
    if (_q.text.trim().isNotEmpty) params['q'] = _q.text.trim();
    if (_genre.isNotEmpty) params['genre'] = _genre;
    if (_location.text.trim().isNotEmpty) params['location'] = _location.text.trim();
    if (_openOnly) params['status'] = 'open';
    setState(() {
      _future = dio.get('/gigs', queryParameters: params).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, Gig.fromJson),
          );
    });
  }

  void _clearFilters() {
    _q.clear();
    _location.clear();
    setState(() {
      _genre = '';
      _openOnly = false;
    });
    _offset = 0;
    _reload();
  }

  /// Toggle between the full board and only gigs that can still be applied
  /// to. The filter is sent to the server, not applied to the current page.
  void _showOpenOnly() {
    _q.clear();
    _location.clear();
    _genre = '';
    _offset = 0;
    setState(() => _openOnly = !_openOnly);
    _reload();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_openOnly
            ? 'Showing gigs that are still open.'
            : 'Showing all gigs.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return pagePadding(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---- Page head -----------------------------------------------------
          const PageHead(
            eyebrow: 'Live opportunities',
            title: 'Find your next stage.',
            subtitle:
                'Discover paid gigs, connect with venues, and make your next move.',
            padding: EdgeInsets.only(bottom: 26),
          ),

          // ---- Filter panel ---------------------------------------------------
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: MusikaColors.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: MusikaColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth > 660;
                    final search = _LabelledField(
                      label: 'Search opportunities',
                      child: TextField(
                        controller: _q,
                        onSubmitted: (_) {
                          _offset = 0;
                          _reload();
                        },
                        decoration: const InputDecoration(
                          hintText: 'Try "acoustic" or "vocalist"',
                          prefixIcon: Icon(Icons.search, size: 17, color: MusikaColors.muted2),
                        ),
                      ),
                    );
                    final location = _LabelledField(
                      label: 'Location',
                      child: TextField(
                        controller: _location,
                        onSubmitted: (_) {
                          _offset = 0;
                          _reload();
                        },
                        decoration: const InputDecoration(
                          hintText: 'City or area',
                          prefixIcon: Icon(Icons.place_outlined, size: 17, color: MusikaColors.muted2),
                        ),
                      ),
                    );
                    final genre = _LabelledField(
                      label: 'Genre',
                      child: FilterDropdown<String>(
                        value: _genre,
                        items: _genres
                            .map((g) => DropdownMenuItem(value: g, child: Text(g.isEmpty ? 'Any genre' : g)))
                            .toList(),
                        onChanged: (v) {
                          setState(() => _genre = v ?? '');
                          _offset = 0;
                          _reload();
                        },
                      ),
                    );
                    final clear = Padding(
                      padding: const EdgeInsets.only(top: 26),
                      child: ElevatedButton(
                        onPressed: _clearFilters,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MusikaColors.accent,
                          foregroundColor: MusikaColors.accentInk,
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        child: const Text('Clear filters'),
                      ),
                    );

                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: search),
                          const SizedBox(width: 14),
                          Expanded(flex: 2, child: location),
                          const SizedBox(width: 14),
                          Expanded(flex: 2, child: genre),
                          const SizedBox(width: 14),
                          clear,
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        search,
                        const SizedBox(height: 14),
                        location,
                        const SizedBox(height: 14),
                        genre,
                        const SizedBox(height: 14),
                        clear,
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // ---- Results --------------------------------------------------------
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > 640;
              final heading = Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    'Upcoming gigs',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: MusikaColors.text,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _openOnly
                          ? 'Showing gigs that are still open.'
                          : 'Showing every gig on the board.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: MusikaColors.muted,
                      ),
                    ),
                  ),
                ],
              );
              final sort = SizedBox(
                width: wide ? 190 : double.infinity,
                child: FilterDropdown<String>(
                  value: _sort,
                  items: const [
                    DropdownMenuItem(value: 'date', child: Text('Upcoming gigs')),
                    DropdownMenuItem(value: 'budget', child: Text('Highest budget')),
                    DropdownMenuItem(value: 'newest', child: Text('Newest first')),
                  ],
                  onChanged: (v) {
                    setState(() => _sort = v ?? 'date');
                    _offset = 0;
                    _reload();
                  },
                ),
              );
              if (!wide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [heading, const SizedBox(height: 12), sort],
                );
              }
              return Row(
                children: [Expanded(child: heading), const SizedBox(width: 16), sort],
              );
            },
          ),
          const SizedBox(height: 18),

          // Genre pills, with the open-only shortcut at the end.
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterPill(
                key: const Key('genre-all'),
                label: 'All gigs',
                // Only the one filter the user picked should look active.
                selected: _genre.isEmpty && !_openOnly,
                onTap: () {
                  setState(() {
                    _genre = '';
                    _openOnly = false;
                  });
                  _offset = 0;
                  _reload();
                },
              ),
              for (final g in _genres.where((g) => g.isNotEmpty))
                FilterPill(
                  key: Key('genre-$g'),
                  label: g,
                  selected: _genre == g,
                  onTap: () {
                    setState(() {
                      _genre = _genre == g ? '' : g;
                      // Picking a genre leaves the open-only shortcut.
                      _openOnly = false;
                    });
                    _offset = 0;
                    _reload();
                  },
                ),
              FilterPill(
                key: const Key('open-only'),
                label: 'Open only',
                selected: _openOnly,
                onTap: _showOpenOnly,
              ),
            ],
          ),
          const SizedBox(height: 20),

          AnimatedResults<MusikaPage<Gig>>(
            future: _future,
            resultsKey:
                '${_q.text}|${_location.text}|$_genre|$_openOnly|$_sort|$_offset',
            loadingLabel: 'Loading gigs…',
            isEmpty: (page) => page.items.isEmpty,
            errorBuilder: (context, error) => ErrorView(
              message: error is DioException
                  ? parseDioError(error).message
                  : 'Couldn\'t load gigs. Please retry.',
              onRetry: _reload,
            ),
            builder: (context, page) {
              if (page.items.isEmpty) {
                return EmptyView(
                  title: 'No gigs found',
                  hint: 'Try widening your search or clearing the filters.',
                  action: TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Clear filters'),
                  ),
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < page.items.length; i++)
                    StaggeredReveal(
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _OpportunityCard(gig: page.items[i]),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(right: 28),
                    child: Pagination(
                      offset: _offset,
                      limit: _limit,
                      total: page.total,
                      unit: 'gigs',
                      onPrevious: () {
                        setState(
                          () => _offset = (_offset - _limit).clamp(0, page.total),
                        );
                        _reload();
                      },
                      onNext: () {
                        setState(() => _offset += _limit);
                        _reload();
                      },
                    ),
                  ),
                  const SizedBox(height: 26),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.music_note_outlined,
                          size: 15,
                          color: MusikaColors.accent,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Your next pivot gig could be right here.',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            color: MusikaColors.muted.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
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

/// A field with its label sitting ABOVE the input.
class _LabelledField extends StatelessWidget {
  final String label;
  final Widget child;
  const _LabelledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 7),
          child,
        ],
      );
}

/// The opportunity card from the reference design: one wide row per gig,
/// with the facts on the left and the budget and apply action on the right.
class _OpportunityCard extends StatelessWidget {
  final Gig gig;
  const _OpportunityCard({required this.gig});

  @override
  Widget build(BuildContext context) {
    final g = gig;
    final facts = <Widget>[
      if ((g.clientName ?? '').isNotEmpty)
        _Meta(icon: null, text: g.clientName!),
      _Meta(
        icon: Icons.place_outlined,
        text: g.location.isEmpty ? 'Metro Manila' : g.location,
      ),
      _Meta(icon: Icons.calendar_today_outlined, text: formatDateShort(g.date)),
    ];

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
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 17.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.4,
                color: MusikaColors.text,
              ),
            ),
            StatusChip(status: g.status),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var i = 0; i < facts.length; i++) ...[
              if (i > 0)
                const Text(
                  '·',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: MusikaColors.muted2,
                  ),
                ),
              facts[i],
            ],
          ],
        ),
        if (g.genreNeeded.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in g.genreNeeded.split(','))
                if (tag.trim().isNotEmpty) _Tag(tag.trim()),
            ],
          ),
        ],
      ],
    );

    final price = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          formatPeso(g.budget),
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: MusikaColors.text,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Budget',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            color: MusikaColors.muted,
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => context.go('/gigs/${g.id}'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Text(g.status == 'open' ? 'Apply now' : 'View gig'),
        ),
      ],
    );

    final card = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.go('/gigs/${g.id}'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          decoration: BoxDecoration(
            color: MusikaColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MusikaColors.border),
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              if (c.maxWidth < 620) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    details,
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatPeso(g.budget),
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5,
                                  color: MusikaColors.text,
                                ),
                              ),
                              const Text(
                                'Budget',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11.5,
                                  color: MusikaColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => context.go('/gigs/${g.id}'),
                          child: Text(
                              g.status == 'open' ? 'Apply now' : 'View gig'),
                        ),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: details),
                  const SizedBox(width: 20),
                  price,
                ],
              );
            },
          ),
        ),
      ),
    );
    return HoverLift(child: card);
  }
}

/// A small outlined tag, used for the genres a gig asks for.
class _Tag extends StatelessWidget {
  final String text;
  const _Tag(this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: MusikaColors.bgSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: MusikaColors.border),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: MusikaColors.muted,
          ),
        ),
      );
}

class _Meta extends StatelessWidget {
  final IconData? icon;
  final String text;
  const _Meta({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: MusikaColors.muted2),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: MusikaColors.muted),
          ),
        ],
      );
}
