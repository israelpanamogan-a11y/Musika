import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import 'admin_colors.dart';
import 'admin_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';
import 'admin_ui.dart';

/// Admin-only monetization overview: phase state, growth metrics and the
/// controls that are safe to expose in the prototype.
class AdminMonetizationScreen extends ConsumerStatefulWidget {
  const AdminMonetizationScreen({super.key});

  @override
  ConsumerState<AdminMonetizationScreen> createState() =>
      _AdminMonetizationScreenState();
}

class _AdminMonetizationScreenState
    extends ConsumerState<AdminMonetizationScreen> {
  late Future<AdminMonetization> _future;
  final _rate = TextEditingController();
  final _boost7 = TextEditingController();
  final _boost30 = TextEditingController();
  final _spotlight = TextEditingController();
  bool _rateLoaded = false;
  bool _pricesLoaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _rate.dispose();
    _boost7.dispose();
    _boost30.dispose();
    _spotlight.dispose();
    super.dispose();
  }

  Future<AdminMonetization> _load() async {
    final res = await ref.read(dioProvider).get('/admin/monetization');
    return AdminMonetization.fromJson(res.data as Map<String, dynamic>);
  }

  void _reload() => setState(() {
    _future = _load();
  });

  Future<void> _patch(Map<String, dynamic> body, String message) async {
    setState(() => _saving = true);
    try {
      await ref.read(dioProvider).patch('/admin/monetization', data: body);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
        _reload();
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(parseDioError(e).message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveRate() async {
    final value = double.tryParse(_rate.text.trim());
    if (value == null || value < 0 || value > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enter a rate from 0 to 100.')),
      );
      return;
    }
    await _patch(
      {'booking_fee_percent': value.toStringAsFixed(2)},
      'Booking-fee rate updated to ${value.toStringAsFixed(1)}%.',
    );
  }

  Future<void> _savePromotionPrices() async {
    final values = [
      double.tryParse(_boost7.text.trim()),
      double.tryParse(_boost30.text.trim()),
      double.tryParse(_spotlight.text.trim()),
    ];
    if (values.any((v) => v == null || v < 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enter valid promotion prices.')),
      );
      return;
    }
    await _patch(
      {
        'boost_7d_price': values[0]!.toStringAsFixed(2),
        'boost_30d_price': values[1]!.toStringAsFixed(2),
        'spotlight_price': values[2]!.toStringAsFixed(2),
      },
      'Planned promotion prices updated.',
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild the page with the new palette when the admin theme changes.
    ref.watch(adminDarkProvider);
    return pagePadding(
      maxWidth: 1180,
      child: FutureBuilder<AdminMonetization>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return LoadingView(label: 'Loading monetization overview…');
          }
          if (snap.hasError || !snap.hasData) {
            return ErrorView(
              message: snap.error is DioException
                  ? parseDioError(snap.error! as DioException).message
                  : 'Could not load the monetization overview.',
              onRetry: _reload,
            );
          }
          final data = snap.data!;
          final status = data.status;
          final stats = data.stats;
          final phase3 = status.phases.firstWhere(
            (p) => p.phase == 3,
            orElse: () => status.phases.isEmpty
                ? MonetizationPhase(
                    phase: 3,
                    key: 'booking_fees',
                    name: 'Venue booking fees',
                    timeline: '',
                    summary: '',
                    status: 'locked',
                    active: false,
                    implemented: false,
                  )
                : status.phases.last,
          );
          if (!_rateLoaded) {
            _rate.text = status.bookingFee.percent.toStringAsFixed(2);
            _rateLoaded = true;
          }
          if (!_pricesLoaded) {
            for (final item in status.promotions.items) {
              if (item.key == 'boost_7d') _boost7.text = item.price.toStringAsFixed(2);
              if (item.key == 'boost_30d') _boost30.text = item.price.toStringAsFixed(2);
              if (item.key == 'genre_spotlight') {
                _spotlight.text = item.price.toStringAsFixed(2);
              }
            }
            _pricesLoaded = true;
          }

          return LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth >= 700;
              Future<void> onToggle(bool value) => _patch(
                    {'booking_fees_enabled': value},
                    value
                        ? 'Phase 3 booking fees activated.'
                        : 'Phase 3 booking fees disabled.',
                  );
              return Padding(
                padding: EdgeInsets.all(wide ? 28 : 16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 1180),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AdminPageHeader(
                          title: 'Monetization',
                          subtitle:
                              'Monitor growth and turn on revenue phases only when their conditions and integrations are ready.',
                          action: OutlinedButton(
                            onPressed: _reload,
                            child: Text('Refresh'),
                          ),
                        ),
                        _CurrentPhaseBanner(status: status),
                        SizedBox(height: 24),
                        _Section('Platform growth'),
                        SizedBox(height: 12),
                        _StatGrid(
                          maxColumns: 4,
                          children: [
                            _StatCard(
                              key: Key('adminRegisteredMusicians'),
                              label: 'Registered musicians',
                              value: '${stats.registeredMusicians}',
                              hint: 'All time',
                            ),
                            _StatCard(
                              key: Key('adminRegisteredVenues'),
                              label: 'Registered venues',
                              value: '${stats.registeredVenues}',
                              hint: 'All time',
                            ),
                            _StatCard(
                              key: Key('adminActiveVenues'),
                              label: 'Active venues',
                              value: '${stats.activeVenues}',
                              hint: 'Pass or a gig in the last 30 days',
                            ),
                            _StatCard(
                              key: Key('adminMonthlyBookings'),
                              label: 'Bookings this month',
                              value: '${stats.monthlySuccessfulBookings}',
                              hint:
                                  'Target: ${stats.monthlyBookingTarget} for Phase 5',
                              progress: stats.monthlyBookingTarget == 0
                                  ? 0
                                  : stats.monthlySuccessfulBookings /
                                      stats.monthlyBookingTarget,
                            ),
                          ],
                        ),
                        SizedBox(height: 24),
                        _Section(
                          'Revenue monitoring',
                          note: 'Only verified payments are counted',
                        ),
                        SizedBox(height: 12),
                        _StatGrid(
                          maxColumns: 5,
                          children: [
                            _StatCard(
                              key: Key('adminPromotionRevenue'),
                              label: 'Promotion revenue',
                              value: formatPeso(stats.promotionRevenue),
                              hint: 'Phase 2 not active',
                            ),
                            _StatCard(
                              key: Key('adminBookingFeeRevenue'),
                              label: 'Venue booking fees',
                              value: formatPeso(stats.bookingFeeRevenue),
                              hint: status.bookingFee.enabled
                                  ? '${status.bookingFee.percent}% active'
                                  : 'Phase 3 not active',
                            ),
                            _StatCard(
                              key: Key('adminSubscriptionRevenue'),
                              label: 'Subscription revenue',
                              value: formatPeso(stats.subscriptionRevenue),
                              hint: 'Manual verification',
                              highlight: true,
                            ),
                            _StatCard(
                              key: Key('adminCommissionRevenue'),
                              label: 'Transaction commissions',
                              value: formatPeso(stats.commissionRevenue),
                              hint: 'Phase 5 not active',
                            ),
                            _StatCard(
                              key: Key('adminRecruitmentRevenue'),
                              label: 'Recruitment success fees',
                              value: formatPeso(stats.recruitmentFeeRevenue),
                              hint:
                                  '${formatPeso(stats.recruitmentFeePending)} pending verification',
                              linkLabel: 'Open placements →',
                              onLink: () => context.go('/admin/recruitment'),
                            ),
                          ],
                        ),
                        SizedBox(height: 24),
                        _Section('Phase roadmap'),
                        SizedBox(height: 10),
                        for (final phase in status.phases)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _PhaseRow(
                              phase: phase,
                              saving: _saving,
                              monthlyBookings: stats.monthlySuccessfulBookings,
                              monthlyTarget: stats.monthlyBookingTarget,
                              onTogglePhase3: onToggle,
                            ),
                          ),
                        SizedBox(height: 16),
                        _Section('Activation controls'),
                        SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, inner) {
                            final two = inner.maxWidth >= 900;
                            final controls = _Controls(
                              phase3: phase3,
                              status: status,
                              stats: stats,
                              rate: _rate,
                              saving: _saving,
                              onTogglePhase3: onToggle,
                              onSaveRate: _saveRate,
                            );
                            final prices = _PromotionPriceControls(
                              boost7: _boost7,
                              boost30: _boost30,
                              spotlight: _spotlight,
                              saving: _saving,
                              onSave: _savePromotionPrices,
                            );
                            if (!two) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  controls,
                                  SizedBox(height: 14),
                                  prices,
                                ],
                              );
                            }
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 5, child: controls),
                                SizedBox(width: 14),
                                Expanded(flex: 6, child: prices),
                              ],
                            );
                          },
                        ),
                        SizedBox(height: 18),
                        AcademicControlsNote(),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String text;
  final String? note;
  const _Section(this.text, {this.note});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Text(
        text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: AdminColors.text,
        ),
      ),
      if (note != null) ...[
        SizedBox(width: 8),
        Text(
          note!,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            color: AdminColors.muted2,
          ),
        ),
      ],
    ],
  );
}

class _CurrentPhaseBanner extends StatelessWidget {
  final MonetizationStatus status;
  const _CurrentPhaseBanner({required this.status});

  @override
  Widget build(BuildContext context) {
    final phase = status.phases.firstWhere(
      (p) => p.phase == status.currentPhase,
      orElse: () => status.phases.isEmpty
          ? MonetizationPhase(
              phase: 1,
              key: 'initial_growth',
              name: 'Initial growth',
              timeline: '',
              summary: '',
              status: 'active',
              active: true,
              implemented: true,
            )
          : status.phases.first,
    );
    final total = status.phases.isEmpty ? 5 : status.phases.length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: AdminColors.accent.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AdminColors.accent.withValues(alpha: 0.28),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final progress = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Phase ${status.currentPhase} of $total',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        color: AdminColors.muted,
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      status.currentPhase >= total
                          ? 'Final phase'
                          : 'Next: Phase ${status.currentPhase + 1}',
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        color: AdminColors.muted2,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: status.currentPhase / total,
                  minHeight: 5,
                  backgroundColor: AdminColors.border,
                  color: AdminColors.accent,
                ),
              ),
            ],
          );
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current phase',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10.5,
                  color: AdminColors.muted,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Phase ${status.currentPhase}: ${phase.name}',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: AdminColors.text,
                ),
              ),
              SizedBox(height: 6),
              Text(
                '${phase.timeline}. ${phase.summary}',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  height: 1.5,
                  color: AdminColors.muted,
                ),
              ),
            ],
          );
          if (c.maxWidth < 720) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [copy, SizedBox(height: 16), progress],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: copy),
              SizedBox(width: 28),
              SizedBox(width: 230, child: progress),
            ],
          );
        },
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  final List<Widget> children;
  final int maxColumns;
  const _StatGrid({required this.children, this.maxColumns = 4});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 700
            ? maxColumns
            : (c.maxWidth >= 420 ? 2 : 1);
        final spacing = 12.0;
        final width = (c.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? hint;
  final bool highlight;
  final double? progress;
  final String? linkLabel;
  final VoidCallback? onLink;

  const _StatCard({
    super.key,
    required this.label,
    required this.value,
    this.hint,
    this.highlight = false,
    this.progress,
    this.linkLabel,
    this.onLink,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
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
            color: AdminColors.muted,
          ),
        ),
        SizedBox(height: 10),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: highlight ? AdminColors.accent : AdminColors.text,
          ),
        ),
        if (hint != null) ...[
          SizedBox(height: 4),
          Text(
            hint!,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              height: 1.4,
              color: AdminColors.muted2,
            ),
          ),
        ],
        if (progress != null) ...[
          SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: progress!.clamp(0.0, 1.0),
              minHeight: 3,
              backgroundColor: AdminColors.border,
              color: AdminColors.accent,
            ),
          ),
        ],
        if (linkLabel != null) ...[
          SizedBox(height: 4),
          InkWell(
            onTap: onLink,
            child: Text(
              linkLabel!,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AdminColors.accent,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _PhaseRow extends StatelessWidget {
  final MonetizationPhase phase;
  final bool saving;
  final int monthlyBookings;
  final int monthlyTarget;
  final ValueChanged<bool> onTogglePhase3;

  const _PhaseRow({
    required this.phase,
    required this.saving,
    required this.monthlyBookings,
    required this.monthlyTarget,
    required this.onTogglePhase3,
  });

  @override
  Widget build(BuildContext context) {
    final active = phase.status == 'active';
    final available = phase.status == 'available';
    final locked = phase.status == 'locked';
    final color = active
        ? AdminColors.accent
        : available
            ? AdminColors.amber
            : AdminColors.muted2;
    final cta = switch (phase.status) {
      'available' => ElevatedButton(
          onPressed: saving ? null : () => onTogglePhase3(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AdminColors.accent,
            foregroundColor: AdminColors.accentInk,
            elevation: 0,
            shape: StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            textStyle: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: Text('Turn on'),
        ),
      'locked' => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 14, color: AdminColors.muted2),
            SizedBox(width: 5),
            Text(
              'Locked',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                color: AdminColors.muted2,
              ),
            ),
          ],
        ),
      _ => Text(
          active ? '' : 'Not ready',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            color: AdminColors.muted2,
          ),
        ),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: active
            ? AdminColors.accent.withValues(alpha: 0.045)
            : AdminColors.panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active
              ? AdminColors.accent.withValues(alpha: 0.32)
              : AdminColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 27,
            height: 27,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? AdminColors.accent : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: active
                    ? AdminColors.accent
                    : available
                        ? AdminColors.amber.withValues(alpha: 0.6)
                        : AdminColors.border,
              ),
            ),
            child: Text(
              '${phase.phase}',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: active ? AdminColors.accentInk : color,
              ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      phase.name,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AdminColors.text,
                      ),
                    ),
                    _PhasePill(
                      label: active
                          ? 'Active'
                          : available
                              ? 'Available'
                              : locked
                                  ? 'Locked'
                                  : 'Planned',
                      color: active
                          ? AdminColors.accent
                          : available
                              ? AdminColors.amber
                              : locked
                                  ? AdminColors.red
                                  : AdminColors.muted2,
                    ),
                  ],
                ),
                SizedBox(height: 5),
                Text(
                  '${phase.timeline}. ${phase.summary}',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    height: 1.45,
                    color: AdminColors.muted,
                  ),
                ),
                if (phase.activationCondition != null &&
                    phase.activationCondition!.isNotEmpty) ...[
                  SizedBox(height: 3),
                  Text(
                    phase.activationCondition!,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      height: 1.4,
                      color: AdminColors.muted2,
                    ),
                  ),
                ],
                if (phase.phase == 5) ...[
                  SizedBox(height: 7),
                  Text(
                    '$monthlyBookings of $monthlyTarget bookings this month',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 9.5,
                      color: AdminColors.muted2,
                    ),
                  ),
                  SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: monthlyTarget == 0
                          ? 0
                          : (monthlyBookings / monthlyTarget).clamp(0.0, 1.0),
                      minHeight: 3,
                      backgroundColor: AdminColors.border,
                      color: AdminColors.accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 12),
          cta,
        ],
      ),
    );
  }
}

class _PhasePill extends StatelessWidget {
  final String label;
  final Color color;

  const _PhasePill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  final MonetizationPhase phase3;
  final MonetizationStatus status;
  final MonetizationStats stats;
  final TextEditingController rate;
  final bool saving;
  final ValueChanged<bool> onTogglePhase3;
  final VoidCallback onSaveRate;

  const _Controls({
    required this.phase3,
    required this.status,
    required this.stats,
    required this.rate,
    required this.saving,
    required this.onTogglePhase3,
    required this.onSaveRate,
  });

  @override
  Widget build(BuildContext context) {
    final canToggle = phase3.toggleable;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Venue booking fee',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AdminColors.text,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Charged to venues on successfully confirmed bookings. Musicians never pay it.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              height: 1.45,
              color: AdminColors.muted,
            ),
          ),
          SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Turn on Phase 3',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AdminColors.text,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      status.bookingFee.enabled
                          ? 'On. The fee applies to new confirmed bookings.'
                          : 'Off. No fee is being charged.',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        color: AdminColors.muted2,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: Key('adminPhase3Toggle'),
                value: status.bookingFee.enabled,
                onChanged: saving || !canToggle ? null : onTogglePhase3,
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            'Fee rate',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              color: AdminColors.muted2,
            ),
          ),
          SizedBox(height: 6),
          SizedBox(
            height: 42,
            child: TextField(
              key: Key('adminBookingFeeRate'),
              controller: rate,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(fontFamily: 'Inter', fontSize: 12),
              decoration: InputDecoration(
                suffixText: '%',
                filled: true,
                fillColor: AdminColors.bg,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AdminColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AdminColors.border),
                ),
              ),
            ),
          ),
          SizedBox(height: 10),
          ElevatedButton(
            key: Key('adminSaveRate'),
            onPressed: saving ? null : onSaveRate,
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.accent,
              foregroundColor: AdminColors.accentInk,
              elevation: 0,
              shape: StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              textStyle: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(saving ? 'Saving…' : 'Save rate'),
          ),
        ],
      ),
    );
  }
}

class _PromotionPriceControls extends StatelessWidget {
  final TextEditingController boost7;
  final TextEditingController boost30;
  final TextEditingController spotlight;
  final bool saving;
  final VoidCallback onSave;

  const _PromotionPriceControls({
    required this.boost7,
    required this.boost30,
    required this.spotlight,
    required this.saving,
    required this.onSave,
  });

  InputDecoration _priceDecoration(String label) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: color),
        );
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 10.5,
        color: AdminColors.muted2,
      ),
      filled: true,
      fillColor: AdminColors.bg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: border(AdminColors.border),
      enabledBorder: border(AdminColors.border),
      focusedBorder: border(AdminColors.accent.withValues(alpha: 0.5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Planned promotion prices',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AdminColors.text,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Shown to nobody yet. Used when Phase 2 checkout is built.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              height: 1.45,
              color: AdminColors.muted,
            ),
          ),
          SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) {
              final gig = TextField(
                key: Key('adminBoost7Price'),
                controller: boost7,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(fontFamily: 'Inter', fontSize: 12),
                decoration: _priceDecoration('Gig Boost'),
              );
              final spotlightField = TextField(
                key: Key('adminSpotlightPrice'),
                controller: spotlight,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(fontFamily: 'Inter', fontSize: 12),
                decoration: _priceDecoration('Genre Spotlight'),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (c.maxWidth >= 480)
                    Row(
                      children: [
                        Expanded(child: gig),
                        SizedBox(width: 10),
                        Expanded(child: spotlightField),
                      ],
                    )
                  else ...[
                    gig,
                    SizedBox(height: 10),
                    spotlightField,
                  ],
                  SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ElevatedButton(
                      key: Key('adminSavePromotionPrices'),
                      onPressed: saving ? null : onSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminColors.accent,
                        foregroundColor: AdminColors.accentInk,
                        elevation: 0,
                        shape: StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        textStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: Text(saving ? 'Saving…' : 'Save prices'),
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

class _PendingBulkPurchases extends ConsumerStatefulWidget {
  const _PendingBulkPurchases();

  @override
  ConsumerState<_PendingBulkPurchases> createState() =>
      _PendingBulkPurchasesState();
}

class _PendingBulkPurchasesState extends ConsumerState<_PendingBulkPurchases> {
  late Future<List<AdminBulkPurchase>> _future;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<AdminBulkPurchase>> _load() async {
    final res = await ref.read(dioProvider).get(
      '/admin/bulk-search/purchases',
      queryParameters: {'status': 'pending_payment'},
    );
    return ((res.data as List?) ?? [])
        .map((e) => AdminBulkPurchase.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void _reload() => setState(() {
    _future = _load();
  });

  Future<void> _verify(AdminBulkPurchase purchase) async {
    final controller = TextEditingController();
    final reference = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminColors.panel,
        title: Text('Verify ${purchase.packageName}'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${purchase.recruiterName} (${purchase.recruiterEmail}) · '
                '${formatPeso(purchase.price)}',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  height: 1.45,
                  color: AdminColors.muted,
                ),
              ),
              SizedBox(height: 12),
              TextField(
                key: Key('adminPaymentReference'),
                controller: controller,
                decoration: InputDecoration(
                  labelText: 'Verified payment reference',
                  hintText: 'GCash / bank reference',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
            child: Text('Verify & activate'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reference == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(dioProvider).post(
        '/admin/bulk-search/purchases/${purchase.id}/verify',
        data: {'provider_reference': reference},
      );
      _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bulk search purchase activated.')),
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AdminBulkPurchase>>(
      future: _future,
      builder: (context, snap) {
        final items = snap.data ?? [];
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AdminColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AdminColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bulk search payments awaiting verification',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AdminColors.text,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'One-time Bulk Talent Search purchases stay inactive until an '
                'administrator confirms the real payment reference.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  height: 1.4,
                  color: AdminColors.muted,
                ),
              ),
              SizedBox(height: 12),
              if (snap.connectionState == ConnectionState.waiting)
                Text(
                  'Loading…',
                  style: TextStyle(fontFamily: 'Inter', color: AdminColors.muted),
                )
              else if (items.isEmpty)
                Text(
                  'No pending bulk-search purchases.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: AdminColors.muted,
                  ),
                )
              else
                for (final purchase in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${purchase.recruiterName} · ${purchase.packageName} · '
                            '${formatPeso(purchase.price)} · '
                            '${purchase.transaction?.paymentReference ?? '—'}',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11.5,
                              height: 1.4,
                              color: AdminColors.text,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _busy ? null : () => _verify(purchase),
                          child: Text('Verify'),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class AcademicControlsNote extends StatelessWidget {
  const AcademicControlsNote({super.key});

  @override
  Widget build(BuildContext context) => Text(
    'Prototype only. No payment or transaction is recorded as successful '
    'without a real payment integration.',
    style: TextStyle(
      fontFamily: 'Inter',
      fontSize: 11,
      color: AdminColors.muted2,
    ),
  );
}
