/// The role dashboard: your own profile, what needs your reply, the numbers
/// at a glance, and your recent activity.
library;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/api/photo_service.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/decorations.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';
import '../../core/widgets/pricing_widgets.dart';
import 'recruitment_dashboard_card.dart';
import 'venue_membership_card.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _photoBusy = false;
  String? _photoError;

  /// Held in state so a rebuild (after a photo upload) does not fire another
  /// request; [_reload] is the only thing that creates a new one.
  late Future<Dashboard> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Dashboard> _load() async {
    final res = await ref.read(dioProvider).get('/dashboard');
    return Dashboard.fromJson(res.data as Map<String, dynamic>);
  }

  void _reload() => setState(() => _future = _load());

  /// Upload (or replace) the signed-in user's photo.
  Future<void> _pickPhoto() async {
    setState(() {
      _photoBusy = true;
      _photoError = null;
    });
    final outcome = await ref.read(photoServiceProvider).pickAndUpload();
    if (!mounted) return;
    if (outcome.cancelled) {
      setState(() => _photoBusy = false);
      return;
    }
    if (outcome.error != null) {
      setState(() {
        _photoBusy = false;
        _photoError = outcome.error;
      });
      return;
    }
    setState(() => _photoBusy = false);
    await ref.read(authProvider.notifier).refreshUser();
    _reload();
  }

  Future<void> _removePhoto() async {
    setState(() {
      _photoBusy = true;
      _photoError = null;
    });
    final outcome = await ref.read(photoServiceProvider).remove();
    if (!mounted) return;
    setState(() {
      _photoBusy = false;
      if (outcome.error != null) _photoError = outcome.error;
    });
    await ref.read(authProvider.notifier).refreshUser();
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    if (user == null) return const LoadingView();

    return pagePadding(
      maxWidth: 820,
      child: FutureBuilder<Dashboard>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const LoadingView(label: 'Loading your workspace…');
          }
          if (snap.hasError) {
            return ErrorView(
              message: snap.error is DioException
                  ? parseDioError(snap.error! as DioException).message
                  : 'Couldn\'t load your dashboard.',
              onRetry: _reload,
            );
          }
          final d = snap.data!;
          return _DashboardBody(
            dashboard: d,
            photoBusy: _photoBusy,
            photoError: _photoError,
            onPickPhoto: _pickPhoto,
            onRemovePhoto: _removePhoto,
            onReload: _reload,
          );
        },
      ),
    );
  }
}

class _BulkSearchPromoCard extends StatelessWidget {
  final VoidCallback onOpen;
  const _BulkSearchPromoCard({required this.onOpen});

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
        const Icon(Icons.manage_search, color: MusikaColors.accent),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bulk Talent Search',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: MusikaColors.text,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'One-time packages from ₱499 to discover, shortlist and invite '
                'multiple musicians at once.',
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
        const SizedBox(width: 12),
        OutlinedButton(
          onPressed: onOpen,
          child: const Text('Open'),
        ),
      ],
    ),
  );
}

class _DashboardBody extends StatelessWidget {
  final Dashboard dashboard;
  final bool photoBusy;
  final String? photoError;
  final VoidCallback onPickPhoto;
  final VoidCallback onRemovePhoto;
  final VoidCallback onReload;

  const _DashboardBody({
    required this.dashboard,
    required this.photoBusy,
    required this.photoError,
    required this.onPickPhoto,
    required this.onRemovePhoto,
    required this.onReload,
  });

  @override
  Widget build(BuildContext context) {
    final role = dashboard.role;
    final profile = dashboard.profile;
    final narrow = isPhone(context);

    final cards = <Widget>[
      _ProfileCard(
        profile: profile,
        role: role,
        busy: photoBusy,
        error: photoError,
        onPickPhoto: onPickPhoto,
        onRemovePhoto: onRemovePhoto,
      ),
      _NeedsReplyCard(dashboard: dashboard, role: role),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHead(
          eyebrow: 'Your workspace',
          title: 'Hello, ${profile?.name ?? ''}',
          subtitle: _subtitle(profile),
          titleSize: 44,
          padding: const EdgeInsets.only(bottom: 26),
        ),
        if (role == 'musician') ...[
          const FreeForMusiciansBadge(),
          const SizedBox(height: 18),
        ],
        if (role == 'client') ...[
          if (dashboard.venueMembership != null)
            VenueMembershipCard(
              membership: dashboard.venueMembership!,
              onRenewed: onReload,
            ),
          const SizedBox(height: 18),
        ],
        if (role == 'recruiter' ||
            (role == 'client' &&
                (dashboard.get('recruitment_confirmations_pending') ?? 0) > 0) ||
            (role == 'musician' &&
                (dashboard.get('recruitment_placements_pending') ?? 0) > 0)) ...[
          RecruitmentDashboardCard(dashboard: dashboard, role: role),
          const SizedBox(height: 18),
        ],
        if (role == 'recruiter') ...[
          _BulkSearchPromoCard(onOpen: () => context.go('/bulk-search')),
          const SizedBox(height: 18),
        ],

        // --- the two cards ------------------------------------------------
        if (narrow)
          Column(children: [
            cards[0],
            const SizedBox(height: 16),
            cards[1],
          ])
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 20),
                Expanded(child: cards[1]),
              ],
            ),
          ),
        const SizedBox(height: 34),

        // --- the numbers --------------------------------------------------
        const Text(
          'At a glance',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        _StatGrid(role: role, dashboard: dashboard),
        const SizedBox(height: 30),

        // --- recent activity ----------------------------------------------
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Recent activity',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => context.go(_activityRoute(role)),
              child: const Text('View all'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _ActivityList(role: role, items: dashboard.recentActivity),
        const SizedBox(height: 26),

        // --- the two big buttons -------------------------------------------
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            ElevatedButton(
              onPressed: () => context.go(switch (role) {
                'musician' => '/gigs',
                'client' => '/gigs/new',
                'recruiter' => '/recruitment',
                _ => '/admin',
              }),
              child: Text(switch (role) {
                'musician' => 'Browse gigs',
                'client' => 'Post a gig',
                'recruiter' => 'Open recruitment',
                _ => 'Admin overview',
              }),
            ),
            OutlinedButton(
              onPressed: () => context.go('/musicians'),
              child: const Text('Find musicians'),
            ),
          ],
        ),
      ],
    );
  }

  static String _subtitle(DashboardProfile? profile) {
    if (profile == null) return '';
    final role = switch (profile.role) {
      'musician' => 'Musician',
      'client' => 'Client',
      'recruiter' => 'Recruiter',
      _ => profile.role,
    };
    final parts = <String>[role];
    if (profile.location.isNotEmpty) parts.add(profile.location);
    if (profile.genres.isNotEmpty) parts.add(profile.genres.join(', '));
    return parts.join(' · ');
  }

  static String _activityRoute(String role) => switch (role) {
        'musician' => '/applications/mine',
        'recruiter' => '/invites/mine',
        _ => '/gigs',
      };
}

/// The user's own profile, with how complete it is and the way to fix it.
class _ProfileCard extends StatelessWidget {
  final DashboardProfile? profile;
  final String role;
  final bool busy;
  final String? error;
  final VoidCallback onPickPhoto;
  final VoidCallback onRemovePhoto;

  const _ProfileCard({
    required this.profile,
    required this.role,
    required this.busy,
    required this.error,
    required this.onPickPhoto,
    required this.onRemovePhoto,
  });

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final name = p?.name ?? '';
    final strength = p?.strength ?? 0;

    final statusLine = switch (role) {
      'musician' => (p?.available ?? true)
          ? 'Available for gigs'
          : 'Not taking gigs right now',
      'client' => 'Posting gigs as a venue',
      'recruiter' => 'Sending invites as a label',
      _ => '',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                UserAvatar(
                  photoUrl: p?.photoUrl,
                  name: name,
                  radius: 28,
                  ring: true,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: MusikaColors.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusLine,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: MusikaColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // --- profile strength ------------------------------------------
            Row(
              children: [
                const Text(
                  'Profile strength',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: MusikaColors.muted,
                  ),
                ),
                const Spacer(),
                Text(
                  '$strength%',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (strength / 100).clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: MusikaColors.panel,
                valueColor: const AlwaysStoppedAnimation(MusikaColors.accent),
              ),
            ),
            const SizedBox(height: 14),
            if (error != null)
              Text(
                error!,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  color: MusikaColors.red,
                ),
              )
            else
              Text(
                p?.hint(role == 'musician' ? 'venues' : 'people') ?? '',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  color: MusikaColors.muted,
                ),
              ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: busy ? null : onPickPhoto,
                  child: Text(
                    p?.photoUrl == null ? 'Upload photo' : 'Change photo',
                  ),
                ),
                OutlinedButton(
                  onPressed: busy ? null : () => context.go('/profile/me'),
                  child: const Text('Edit profile'),
                ),
                if (p?.photoUrl != null)
                  TextButton(
                    onPressed: busy ? null : onRemovePhoto,
                    child: const Text('Remove photo'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The card that asks for an answer: an invite to answer, an application to
/// review, or a musician who has not replied.
class _NeedsReplyCard extends StatelessWidget {
  final Dashboard dashboard;
  final String role;

  const _NeedsReplyCard({required this.dashboard, required this.role});

  @override
  Widget build(BuildContext context) {
    final count = dashboard.replyNeededCount;
    final from = dashboard.replyNeededFrom;
    final context_ = dashboard.replyNeededContext;

    final (String headline, String body, String button, String route) = switch (role) {
      'musician' => (
          count == 1 ? '1 invite is waiting' : '$count invites are waiting',
          from == null
              ? 'An invite is waiting for you. Respond soon so the slot stays open.'
              : '$from sent you an invite. Respond soon so the slot stays open.',
          'View invite',
          '/invites/mine',
        ),
      'client' => (
          count == 1 ? '1 applicant is waiting' : '$count applicants are waiting',
          from == null
              ? 'Somebody applied for one of your gigs. Review the applicants and pick one.'
              : '$from applied for ${context_ ?? 'one of your gigs'}. Review the applicants and pick one.',
          'View applicants',
          '/gigs/mine',
        ),
      _ => (
          count == 1 ? '1 invite has no reply' : '$count invites have no reply',
          from == null
              ? 'A musician has not answered your invite yet.'
              : '$from has not answered your invite yet. A nudge often helps.',
          'View invites',
          '/invites/mine',
        ),
    };

    final waiting = count > 0;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: waiting ? const Color(0x0D00E5A0) : MusikaColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: waiting ? const Color(0x4D00E5A0) : MusikaColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Eyebrow('Needs your reply'),
          const SizedBox(height: 12),
          Text(
            waiting ? headline : 'Nothing needs you right now',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            waiting
                ? body
                : 'When something needs your answer it will show up here.',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              height: 1.55,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 20),
          if (waiting)
            ElevatedButton(
              onPressed: () => context.go(route),
              child: Text(button),
            ),
        ],
      ),
    );
  }
}

/// The role's numbers, in a three-column grid.
class _StatGrid extends StatelessWidget {
  final String role;
  final Dashboard dashboard;

  const _StatGrid({required this.role, required this.dashboard});

  @override
  Widget build(BuildContext context) {
    final stats = switch (role) {
      'musician' => [
          _Stat('Pending applications', '${dashboard.get("applications_pending") ?? 0}', Icons.hourglass_empty),
          _Stat('Accepted', '${dashboard.get("applications_accepted") ?? 0}', Icons.check_circle_outline),
          _Stat('Rejected', '${dashboard.get("applications_rejected") ?? 0}', Icons.cancel_outlined),
          _Stat('Upcoming booked gigs', '${dashboard.get("upcoming_booked_gigs") ?? 0}', Icons.calendar_today_outlined),
          _Stat('Average rating', _rating(dashboard.getD('average_rating')), Icons.star_outline),
          _Stat('Reviews', '${dashboard.get("review_count") ?? 0}', Icons.chat_bubble_outline),
        ],
      'client' => [
          _Stat('Total gigs', '${dashboard.get("gigs_total") ?? 0}', Icons.library_music_outlined),
          _Stat('Open gigs', '${dashboard.get("gigs_open") ?? 0}', Icons.mic_outlined),
          _Stat('Applicants awaiting decision', '${dashboard.get("applicants_awaiting_decision") ?? 0}', Icons.people_outline),
          _Stat('Booked gigs', '${dashboard.get("gigs_booked") ?? 0}', Icons.check_circle_outline),
          _Stat('Completed gigs', '${dashboard.get("gigs_completed") ?? 0}', Icons.flag_outlined),
          _Stat('Cancelled gigs', '${dashboard.get("gigs_cancelled") ?? 0}', Icons.cancel_outlined),
        ],
      _ => [
          _Stat('Invites sent', '${dashboard.get("invites_sent") ?? 0}', Icons.send_outlined),
          _Stat('Accepted', '${dashboard.get("invites_accepted") ?? 0}', Icons.check_circle_outline),
          _Stat('Declined', '${dashboard.get("invites_declined") ?? 0}', Icons.cancel_outlined),
          _Stat('Awaiting a reply', '${dashboard.get("invites_pending") ?? 0}', Icons.hourglass_empty),
          _Stat('Recruitment requests', '${dashboard.get("recruitment_requests") ?? 0}', Icons.assignment_outlined),
          _Stat('Pending placements', '${dashboard.get("pending_placements") ?? 0}', Icons.hourglass_top_outlined),
          _Stat('Successful placements', '${dashboard.get("successful_placements") ?? 0}', Icons.verified_outlined),
          _Stat('Recruitment fees', formatPeso(dashboard.getD("recruitment_fees_total")), Icons.receipt_long_outlined),
        ],
    };

    final columns = isPhone(context) ? 1 : (isTablet(context) ? 2 : 3);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: stats.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        mainAxisExtent: 168,
      ),
      itemBuilder: (_, i) => _StatCard(stat: stats[i]),
    );
  }

  static String _rating(double? value) =>
      value == null ? '—' : value.toStringAsFixed(1);
}

class _Stat {
  final String label;
  final String value;
  final IconData icon;
  const _Stat(this.label, this.value, this.icon);
}

class _StatCard extends StatelessWidget {
  final _Stat stat;
  const _StatCard({required this.stat});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  // The icon sits in a small bordered tile, with a sparkline
                  // in the opposite corner, as in the reference.
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: MusikaColors.bgSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: MusikaColors.border),
                    ),
                    child: Icon(stat.icon, size: 18, color: MusikaColors.accent),
                  ),
                  const Spacer(),
                  const SparkLine(),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                stat.value,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                stat.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: MusikaColors.muted,
                ),
              ),
            ],
          ),
        ),
      );
}

/// The list of recent applications, invites and gigs.
class _ActivityList extends StatelessWidget {
  final String role;
  final List<dynamic> items;

  const _ActivityList({required this.role, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(22),
          child: Text(
            'Nothing here yet. Your applications, invites and gigs will show up.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              color: MusikaColors.muted,
            ),
          ),
        ),
      );
    }

    return Card(
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            _ActivityRow(item: items[i] as Map<String, dynamic>),
          ],
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const _ActivityRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final type = (item['type'] ?? '').toString();
    final status = (item['status'] ?? '').toString();
    final rawTitle = (item['title'] ?? '').toString();
    final apiSubtitle = (item['subtitle'] ?? '').toString();

    final (String title, String subtitle) = switch (type) {
      'invite' => ('Invite from $rawTitle', apiSubtitle.isEmpty ? 'Invite' : apiSubtitle),
      'application' => (rawTitle, apiSubtitle.isEmpty ? 'Application' : apiSubtitle),
      'gig' => (rawTitle, apiSubtitle.isEmpty ? 'Gig' : apiSubtitle),
      _ => (rawTitle, apiSubtitle.isEmpty ? type : apiSubtitle),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          UserAvatar(
            name: rawTitle,
            radius: 20,
            initials: initialsOf(rawTitle),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: MusikaColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          StatusChip(status: status),
        ],
      ),
    );
  }
}
