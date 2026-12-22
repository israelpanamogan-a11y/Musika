import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/download_file.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';

class BulkSearchSessionScreen extends ConsumerStatefulWidget {
  final String sessionId;
  const BulkSearchSessionScreen({super.key, required this.sessionId});

  @override
  ConsumerState<BulkSearchSessionScreen> createState() =>
      _BulkSearchSessionScreenState();
}

class _BulkSearchSessionScreenState
    extends ConsumerState<BulkSearchSessionScreen> {
  final _q = TextEditingController();
  final _location = TextEditingController();
  final _province = TextEditingController();
  final _region = TextEditingController();
  String _role = '';
  String _genre = '';
  String _experience = '';
  String _availability = '';
  String _performance = '';

  BulkSearchSessionSummary? _session;
  List<Musician> _shortlist = [];
  List<BulkSearchInvitation> _invitations = [];
  final Set<String> _selected = {};
  final Set<String> _compare = {};
  Future<MusikaPage<Musician>>? _results;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  int get _limit => _session?.shortlistLimit ?? 0;
  int get _remaining => (_limit - _shortlist.length).clamp(0, 1 << 30);
  Set<String> get _shortlistIds => _shortlist.map((m) => m.id).toSet();

  static const _roles = [
    '',
    'Vocalist',
    'Guitarist',
    'Drummer',
    'Keyboardist',
    'Bassist',
    'Other musicians',
  ];
  static const _genres = [
    '',
    'Pop',
    'Rock',
    'Jazz',
    'Acoustic',
    'Classical',
    'R&B',
    'Hip-hop',
    'Alternative',
    'Other genres',
  ];
  static const _experienceLevels = ['', 'Beginner', 'Intermediate', 'Professional'];
  static const _availabilities = [
    '',
    'Available',
    'Currently booked',
    'Open for opportunities',
  ];
  static const _performances = ['', 'Solo', 'Duo', 'Band', 'Session musician'];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _q.dispose();
    _location.dispose();
    _province.dispose();
    _region.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      final results = await Future.wait([
        dio.get('/bulk-search/sessions/${widget.sessionId}'),
        dio.get('/bulk-search/sessions/${widget.sessionId}/shortlist'),
        dio.get('/bulk-search/sessions/${widget.sessionId}/invitations'),
      ]);
      _session = BulkSearchSessionSummary.fromJson(
        results[0].data as Map<String, dynamic>,
      );
      final shortlist = results[1].data as Map<String, dynamic>;
      _shortlist = ((shortlist['items'] as List?) ?? [])
          .map((e) => Musician.fromJson(e as Map<String, dynamic>))
          .toList();
      _invitations = ((results[2].data as List?) ?? [])
          .map((e) => BulkSearchInvitation.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() => _loading = false);
      _search();
    } on DioException catch (e) {
      setState(() {
        _error = parseDioError(e).message;
        _loading = false;
      });
    }
  }

  Map<String, dynamic> _filterParams() {
    final params = <String, dynamic>{'limit': 50};
    if (_q.text.trim().isNotEmpty) params['q'] = _q.text.trim();
    if (_location.text.trim().isNotEmpty) params['location'] = _location.text.trim();
    if (_province.text.trim().isNotEmpty) params['province'] = _province.text.trim();
    if (_region.text.trim().isNotEmpty) params['region'] = _region.text.trim();
    if (_role.isNotEmpty) params['primary_role'] = _role;
    if (_genre.isNotEmpty) params['genre'] = _genre;
    if (_experience.isNotEmpty) params['experience_level'] = _experience;
    if (_performance.isNotEmpty) params['performance_type'] = _performance;
    if (_availability == 'Available') {
      params['availability_status'] = 'available';
    } else if (_availability == 'Currently booked') {
      params['availability_status'] = 'booked';
    } else if (_availability == 'Open for opportunities') {
      params['open_to_opportunities'] = true;
    }
    return params;
  }

  void _search() {
    final future = ref
        .read(dioProvider)
        .get(
          '/bulk-search/sessions/${widget.sessionId}/musicians',
          queryParameters: _filterParams(),
        )
        .then((r) => pageFrom(r.data as Map<String, dynamic>, Musician.fromJson));
    setState(() {
      _selected.clear();
      _results = future;
    });
  }

  void _reset() {
    _q.clear();
    _location.clear();
    _province.clear();
    _region.clear();
    setState(() {
      _role = '';
      _genre = '';
      _experience = '';
      _availability = '';
      _performance = '';
    });
    _search();
  }

  Future<void> _reloadShortlist() async {
    final res = await ref
        .read(dioProvider)
        .get('/bulk-search/sessions/${widget.sessionId}/shortlist');
    final data = res.data as Map<String, dynamic>;
    setState(() {
      _shortlist = ((data['items'] as List?) ?? [])
          .map((e) => Musician.fromJson(e as Map<String, dynamic>))
          .toList();
      _compare.removeWhere((id) => !_shortlistIds.contains(id));
    });
  }

  Future<void> _reloadInvitations() async {
    final res = await ref
        .read(dioProvider)
        .get('/bulk-search/sessions/${widget.sessionId}/invitations');
    setState(() {
      _invitations = ((res.data as List?) ?? [])
          .map((e) => BulkSearchInvitation.fromJson(e as Map<String, dynamic>))
          .toList();
    });
  }

  void _toggleSelected(Musician m) {
    if (_shortlistIds.contains(m.id)) return;
    setState(() {
      if (_selected.contains(m.id)) {
        _selected.remove(m.id);
      } else if (_selected.length < _remaining) {
        _selected.add(m.id);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Only $_remaining shortlist slot${_remaining == 1 ? '' : 's'} remain.',
            ),
          ),
        );
      }
    });
  }

  Future<void> _addSelected() async {
    if (_selected.isEmpty) return;
    setState(() => _busy = true);
    try {
      await ref.read(dioProvider).post(
        '/bulk-search/sessions/${widget.sessionId}/shortlist',
        data: {'musician_ids': _selected.toList()},
      );
      setState(() => _selected.clear());
      await _reloadShortlist();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Added to the shortlist.')),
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

  Future<void> _removeShortlist(Musician m) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(dioProvider)
          .delete('/bulk-search/sessions/${widget.sessionId}/shortlist/${m.id}');
      await _reloadShortlist();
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

  Future<void> _sendInvitations() async {
    if (_shortlist.isEmpty) return;
    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _InviteDialog(count: _shortlist.length),
    );
    if (payload == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final res = await ref.read(dioProvider).post(
        '/bulk-search/sessions/${widget.sessionId}/invitations',
        data: {
          ...payload,
          'musician_ids': _shortlist.map((m) => m.id).toList(),
        },
      );
      final result = BulkSearchInvitationResult.fromJson(
        res.data as Map<String, dynamic>,
      );
      await _reloadInvitations();
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: MusikaColors.panel,
            title: const Text('Invitations sent'),
            content: Text(
              '${result.sent} invitation${result.sent == 1 ? '' : 's'} sent.'
              '${result.skipped.isEmpty ? '' : '\n\nSkipped:\n${result.skipped.join('\n')}'}',
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ],
          ),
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

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final res = await ref
          .read(dioProvider)
          .get('/bulk-search/sessions/${widget.sessionId}/export');
      final export = BulkSearchExport.fromJson(
        res.data as Map<String, dynamic>,
      );
      downloadTextFile(export.filename, export.content);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Shortlist CSV downloaded.')),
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

  void _toggleCompare(String id) {
    setState(() {
      if (_compare.contains(id)) {
        _compare.remove(id);
      } else if (_compare.length < 4) {
        _compare.add(id);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Compare up to 4 musicians at a time.')),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(label: 'Loading bulk search…');
    if (_error != null || _session == null) {
      return ErrorView(message: _error ?? 'Bulk search not found.', onRetry: _loadAll);
    }
    final s = _session!;
    return pagePadding(
      maxWidth: 1180,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHead(
            eyebrow: 'Bulk Talent Search · ${s.packageName}',
            title: s.title,
            subtitle:
                'Filter real musician profiles, shortlist up to ${s.shortlistLimit}, '
                'compare finalists and send individual recruitment invitations.',
            titleSize: 40,
            padding: const EdgeInsets.only(bottom: 18),
          ),
          _UsagePanel(
            shortlistCount: _shortlist.length,
            limit: s.shortlistLimit,
            invitationAccepted: s.invitationAccepted,
            invitationPending: s.invitationPending,
          ),
          const SizedBox(height: 20),
          _FilterPanel(
            q: _q,
            location: _location,
            province: _province,
            region: _region,
            role: _role,
            genre: _genre,
            experience: _experience,
            availability: _availability,
            performance: _performance,
            roles: _roles,
            genres: _genres,
            experiences: _experienceLevels,
            availabilities: _availabilities,
            performances: _performances,
            onRole: (v) => setState(() => _role = v),
            onGenre: (v) => setState(() => _genre = v),
            onExperience: (v) => setState(() => _experience = v),
            onAvailability: (v) => setState(() => _availability = v),
            onPerformance: (v) => setState(() => _performance = v),
            onSearch: _search,
            onReset: _reset,
          ),
          const SizedBox(height: 22),
          _SectionHeader(
            title: 'Search results',
            trailing: Text(
              '${_selected.length} selected',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                color: MusikaColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 10),
          FutureBuilder<MusikaPage<Musician>>(
            future: _results,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: LoadingView(label: 'Searching musicians…'),
                );
              }
              if (snap.hasError) {
                return ErrorView(
                  message: snap.error is DioException
                      ? parseDioError(snap.error! as DioException).message
                      : 'Could not search musicians.',
                  onRetry: _search,
                );
              }
              final items = snap.data?.items ?? [];
              if (items.isEmpty) {
                return const _EmptyBox(
                  title: 'No matching musicians',
                  hint: 'Try a broader role, genre or location filter.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _selected
                              ..clear()
                              ..addAll(
                                items
                                    .where((m) => !_shortlistIds.contains(m.id))
                                    .take(_remaining)
                                    .map((m) => m.id),
                              );
                          });
                        },
                        child: const Text('Select All'),
                      ),
                      OutlinedButton(
                        onPressed: () => setState(_selected.clear),
                        child: const Text('Deselect All'),
                      ),
                      ElevatedButton(
                        onPressed: _busy || _selected.isEmpty ? null : _addSelected,
                        child: Text(
                          'Add Selected to Shortlist (${_selected.length})',
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () => setState(_selected.clear),
                        child: const Text('Clear Selection'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${_shortlist.length} / ${s.shortlistLimit} shortlist slots used · '
                    '${_selected.length} / $s.shortlistLimit musicians selected',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.5,
                      color: MusikaColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final m in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ResultCard(
                        musician: m,
                        selected: _selected.contains(m.id),
                        shortlisted: _shortlistIds.contains(m.id),
                        onToggle: () => _toggleSelected(m),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 28),
          _SectionHeader(
            title: 'Shortlist',
            trailing: Text(
              '${_shortlist.length} / ${s.shortlistLimit}',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                color: MusikaColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: s.shortlistLimit == 0
                  ? 0
                  : (_shortlist.length / s.shortlistLimit).clamp(0, 1),
              minHeight: 6,
              backgroundColor: MusikaColors.bgSoft,
              valueColor: const AlwaysStoppedAnimation<Color>(MusikaColors.accent),
            ),
          ),
          const SizedBox(height: 12),
          if (_shortlist.isEmpty)
            const _EmptyBox(
              title: 'Shortlist is empty',
              hint: 'Select matching musicians above and add them to the shortlist.',
            )
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: _compare.length >= 2
                      ? () => showDialog<void>(
                          context: context,
                          builder: (_) => _CompareDialog(
                            musicians: _shortlist
                                .where((m) => _compare.contains(m.id))
                                .toList(),
                          ),
                        )
                      : null,
                  child: Text('Compare (${_compare.length})'),
                ),
                ElevatedButton(
                  onPressed: _busy ? null : _sendInvitations,
                  child: const Text('Send Bulk Invitations'),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : _export,
                  child: const Text('Download CSV'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final m in _shortlist)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ShortlistCard(
                  musician: m,
                  compare: _compare.contains(m.id),
                  busy: _busy,
                  onCompare: () => _toggleCompare(m.id),
                  onRemove: () => _removeShortlist(m),
                ),
              ),
          ],
          const SizedBox(height: 28),
          _SectionHeader(
            title: 'Invitation status',
            trailing: Text(
              '${_invitations.length} total',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                color: MusikaColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (_invitations.isEmpty)
            const _EmptyBox(
              title: 'No invitations sent',
              hint: 'Invite shortlisted musicians when your project brief is ready.',
            )
          else
            for (final invite in _invitations)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _InvitationRow(invite: invite),
              ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: MusikaColors.text,
          ),
        ),
      ),
      ?trailing,
    ],
  );
}

class _UsagePanel extends StatelessWidget {
  final int shortlistCount;
  final int limit;
  final int invitationAccepted;
  final int invitationPending;

  const _UsagePanel({
    required this.shortlistCount,
    required this.limit,
    required this.invitationAccepted,
    required this.invitationPending,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: MusikaColors.accentSoft,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: MusikaColors.accent.withValues(alpha: 0.3)),
    ),
    child: Wrap(
      spacing: 22,
      runSpacing: 8,
      children: [
        _Usage('Shortlist', '$shortlistCount / $limit'),
        _Usage('Invitations pending', '$invitationPending'),
        _Usage('Invitations accepted', '$invitationAccepted'),
      ],
    ),
  );
}

class _Usage extends StatelessWidget {
  final String label;
  final String value;
  const _Usage(this.label, this.value);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        value,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: MusikaColors.text,
        ),
      ),
      Text(
        label,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 10.5,
          color: MusikaColors.muted,
        ),
      ),
    ],
  );
}

class _FilterPanel extends StatelessWidget {
  final TextEditingController q;
  final TextEditingController location;
  final TextEditingController province;
  final TextEditingController region;
  final String role;
  final String genre;
  final String experience;
  final String availability;
  final String performance;
  final List<String> roles;
  final List<String> genres;
  final List<String> experiences;
  final List<String> availabilities;
  final List<String> performances;
  final ValueChanged<String> onRole;
  final ValueChanged<String> onGenre;
  final ValueChanged<String> onExperience;
  final ValueChanged<String> onAvailability;
  final ValueChanged<String> onPerformance;
  final VoidCallback onSearch;
  final VoidCallback onReset;

  const _FilterPanel({
    required this.q,
    required this.location,
    required this.province,
    required this.region,
    required this.role,
    required this.genre,
    required this.experience,
    required this.availability,
    required this.performance,
    required this.roles,
    required this.genres,
    required this.experiences,
    required this.availabilities,
    required this.performances,
    required this.onRole,
    required this.onGenre,
    required this.onExperience,
    required this.onAvailability,
    required this.onPerformance,
    required this.onSearch,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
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
              final columns = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 600 ? 2 : 1);
              final spacing = 10.0;
              final width = (c.maxWidth - spacing * (columns - 1)) / columns;
              final fields = <Widget>[
                _TextFilter(controller: q, label: 'Search', hint: 'Name or keyword'),
                _DropdownFilter(
                  label: 'Instrument / role',
                  value: role,
                  items: roles,
                  onChanged: onRole,
                ),
                _DropdownFilter(
                  label: 'Genre',
                  value: genre,
                  items: genres,
                  onChanged: onGenre,
                ),
                _DropdownFilter(
                  label: 'Experience',
                  value: experience,
                  items: experiences,
                  onChanged: onExperience,
                ),
                _DropdownFilter(
                  label: 'Availability',
                  value: availability,
                  items: availabilities,
                  onChanged: onAvailability,
                ),
                _DropdownFilter(
                  label: 'Performance type',
                  value: performance,
                  items: performances,
                  onChanged: onPerformance,
                ),
                _TextFilter(controller: location, label: 'City', hint: 'e.g. Manila'),
                _TextFilter(controller: province, label: 'Province', hint: 'e.g. Cebu'),
                _TextFilter(controller: region, label: 'Region', hint: 'e.g. NCR'),
              ];
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final field in fields)
                    SizedBox(width: width, child: field),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton(onPressed: onSearch, child: const Text('Search')),
              OutlinedButton(onPressed: onReset, child: const Text('Reset filters')),
            ],
          ),
        ],
      ),
    );
  }
}

class _TextFilter extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  const _TextFilter({
    required this.controller,
    required this.label,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    decoration: InputDecoration(labelText: label, hintText: hint),
  );
}

class _DropdownFilter extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;
  const _DropdownFilter({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    key: ValueKey('$label-$value'),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final item in items)
        DropdownMenuItem(
          value: item,
          child: Text(item.isEmpty ? 'Any' : item, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) => onChanged(v ?? ''),
  );
}

class _ResultCard extends StatelessWidget {
  final Musician musician;
  final bool selected;
  final bool shortlisted;
  final VoidCallback onToggle;

  const _ResultCard({
    required this.musician,
    required this.selected,
    required this.shortlisted,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final m = musician;
    final location = [m.location, m.province, m.region]
        .where((s) => s.isNotEmpty)
        .join(', ');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MusikaColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected
              ? MusikaColors.accent.withValues(alpha: 0.5)
              : MusikaColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: shortlisted || selected,
            onChanged: shortlisted ? null : (_) => onToggle(),
          ),
          const SizedBox(width: 4),
          UserAvatar(photoUrl: m.photoUrl, name: m.name, radius: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      m.name,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: MusikaColors.text,
                      ),
                    ),
                    if (shortlisted)
                      const _MiniBadge('Shortlisted', MusikaColors.accent),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${m.primaryRole.isEmpty ? 'Musician' : m.primaryRole} · '
                  '${location.isEmpty ? 'Location not set' : location}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: MusikaColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${m.genres.join(' · ')}${m.genres.isEmpty ? '' : ' · '}'
                  '${m.experienceLevel.isEmpty ? 'Experience not set' : m.experienceLevel}'
                  '${m.yearsExperience > 0 ? ' (${m.yearsExperience} yrs)' : ''} · '
                  '${_availabilityLabel(m)}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    height: 1.4,
                    color: MusikaColors.muted2,
                  ),
                ),
                if (m.bio.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    m.bio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      height: 1.45,
                      color: MusikaColors.muted,
                    ),
                  ),
                ],
                if (m.demoLink != null && m.demoLink!.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    'Portfolio: ${m.demoLink}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.5,
                      color: MusikaColors.accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton(
            onPressed: () => context.go('/musicians/${m.id}'),
            child: const Text('View'),
          ),
        ],
      ),
    );
  }
}

class _ShortlistCard extends StatelessWidget {
  final Musician musician;
  final bool compare;
  final bool busy;
  final VoidCallback onCompare;
  final VoidCallback onRemove;

  const _ShortlistCard({
    required this.musician,
    required this.compare,
    required this.busy,
    required this.onCompare,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final m = musician;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MusikaColors.panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: compare
              ? MusikaColors.accent.withValues(alpha: 0.45)
              : MusikaColors.border,
        ),
      ),
      child: Row(
        children: [
          Checkbox(value: compare, onChanged: (_) => onCompare()),
          UserAvatar(photoUrl: m.photoUrl, name: m.name, radius: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.name,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: MusikaColors.text,
                  ),
                ),
                Text(
                  '${m.primaryRole.isEmpty ? 'Musician' : m.primaryRole} · '
                  '${m.genres.take(3).join(', ')} · ${_availabilityLabel(m)}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: MusikaColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: busy ? null : onRemove,
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}

class _InvitationRow extends StatelessWidget {
  final BulkSearchInvitation invite;
  const _InvitationRow({required this.invite});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: MusikaColors.panel,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: MusikaColors.border),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                invite.musicianName ?? 'Musician',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: MusikaColors.text,
                ),
              ),
              Text(
                '${invite.projectName}${invite.roleNeeded.isEmpty ? '' : ' · ${invite.roleNeeded}'}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  color: MusikaColors.muted,
                ),
              ),
            ],
          ),
        ),
        StatusChip(status: invite.status),
      ],
    ),
  );
}

class _MiniBadge extends StatelessWidget {
  final String text;
  final Color color;
  const _MiniBadge(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: 0.35)),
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

class _EmptyBox extends StatelessWidget {
  final String title;
  final String hint;
  const _EmptyBox({required this.title, required this.hint});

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

String _availabilityLabel(Musician m) {
  final s = m.availabilityStatus;
  if (s.isEmpty) return m.available ? 'Available' : 'Currently booked';
  return s[0].toUpperCase() + s.substring(1);
}

class _CompareDialog extends StatelessWidget {
  final List<Musician> musicians;
  const _CompareDialog({required this.musicians});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: MusikaColors.panel,
      title: const Text('Compare musicians'),
      content: SizedBox(
        width: 900,
        height: 480,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            child: DataTable(
              columnSpacing: 24,
              columns: [
                const DataColumn(label: Text('Attribute')),
                for (final m in musicians) DataColumn(label: Text(m.name)),
              ],
              rows: [
                _row('Instrument / role', musicians.map((m) => m.primaryRole).toList()),
                _row('Genres', musicians.map((m) => m.genres.join(', ')).toList()),
                _row(
                  'Experience',
                  musicians
                      .map(
                        (m) => '${m.experienceLevel}'
                            '${m.yearsExperience > 0 ? ' · ${m.yearsExperience} yrs' : ''}',
                      )
                      .toList(),
                ),
                _row(
                  'Location',
                  musicians
                      .map(
                        (m) => [m.location, m.province, m.region]
                            .where((s) => s.isNotEmpty)
                            .join(', '),
                      )
                      .toList(),
                ),
                _row('Availability', musicians.map(_availabilityLabel).toList()),
                _row('Performance type', musicians.map((m) => m.performanceType).toList()),
                _row('Skills', musicians.map((m) => m.skills.join(', ')).toList()),
                _row('Qualifications', musicians.map((m) => m.qualifications).toList()),
                _row('Portfolio', musicians.map((m) => m.demoLink ?? '').toList()),
              ],
            ),
          ),
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }

  DataRow _row(String label, List<String> values) => DataRow(
    cells: [
      DataCell(
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      for (final value in values)
        DataCell(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 11.5),
            ),
          ),
        ),
    ],
  );
}

class _InviteDialog extends StatefulWidget {
  final int count;
  const _InviteDialog({required this.count});

  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  final _project = TextEditingController();
  final _description = TextEditingController();
  final _role = TextEditingController();
  final _location = TextEditingController();
  final _date = TextEditingController();
  final _budget = TextEditingController();
  final _requirements = TextEditingController();
  final _message = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _project.dispose();
    _description.dispose();
    _role.dispose();
    _location.dispose();
    _date.dispose();
    _budget.dispose();
    _requirements.dispose();
    _message.dispose();
    super.dispose();
  }

  void _submit() {
    if (_project.text.trim().isEmpty) {
      setState(() => _error = 'Project or event name is required.');
      return;
    }
    final budget = _budget.text.trim();
    Navigator.pop(context, {
      'project_name': _project.text.trim(),
      'description': _description.text.trim(),
      'role_needed': _role.text.trim(),
      'location': _location.text.trim(),
      'performance_date': _date.text.trim().isEmpty ? null : _date.text.trim(),
      'compensation': budget.isEmpty ? null : budget,
      'requirements': _requirements.text.trim(),
      'message': _message.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: MusikaColors.panel,
      title: Text('Invite ${widget.count} shortlisted musician${widget.count == 1 ? '' : 's'}'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[
                Text(
                  _error!,
                  style: const TextStyle(color: Color(0xFFFF9296)),
                ),
                const SizedBox(height: 8),
              ],
              _InviteField(controller: _project, label: 'Project or event name *'),
              const SizedBox(height: 10),
              _InviteField(controller: _description, label: 'Recruitment description', lines: 3),
              const SizedBox(height: 10),
              _InviteField(controller: _role, label: 'Required musical role'),
              const SizedBox(height: 10),
              _InviteField(controller: _location, label: 'Location'),
              const SizedBox(height: 10),
              _InviteField(controller: _date, label: 'Performance date (YYYY-MM-DD)'),
              const SizedBox(height: 10),
              _InviteField(controller: _budget, label: 'Compensation or budget (₱)'),
              const SizedBox(height: 10),
              _InviteField(controller: _requirements, label: 'Additional requirements', lines: 2),
              const SizedBox(height: 10),
              _InviteField(controller: _message, label: 'Invitation message', lines: 3),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Send Invitations'),
        ),
      ],
    );
  }
}

class _InviteField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final int lines;
  const _InviteField({
    required this.controller,
    required this.label,
    this.lines = 1,
  });

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    minLines: lines,
    maxLines: lines,
    decoration: InputDecoration(labelText: label),
  );
}
