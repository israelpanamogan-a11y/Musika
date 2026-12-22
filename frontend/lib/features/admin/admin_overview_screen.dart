import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/admin.dart';
import 'admin_colors.dart';
import 'admin_theme.dart';
import 'admin_ui.dart';

class AdminOverviewScreen extends ConsumerStatefulWidget {
  const AdminOverviewScreen({super.key});

  @override
  ConsumerState<AdminOverviewScreen> createState() =>
      _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends ConsumerState<AdminOverviewScreen> {
  bool _previewClear = false;
  final List<bool> _routine = [false, false, false, false];

  @override
  Widget build(BuildContext context) {
    // Rebuild the page with the new palette when the admin theme changes.
    ref.watch(adminDarkProvider);
    final async = ref.watch(adminOverviewProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 700;
        final twoColumn = constraints.maxWidth >= 900;
        return Padding(
          padding: EdgeInsets.all(wide ? 28 : 16),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 1220),
              child: async.when(
                loading: () => Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AdminColors.accent,
                    ),
                  ),
                ),
                error: (error, _) => AdminEmpty(
                  icon: Icons.cloud_off_outlined,
                  title: 'Could not load the overview',
                  message: '$error',
                  action: ElevatedButton(
                    onPressed: () => ref.invalidate(adminOverviewProvider),
                    child: Text('Retry'),
                  ),
                ),
                data: (data) => _body(data, wide, twoColumn),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _body(AdminOverview data, bool wide, bool twoColumn) {
    final source = data.attention;
    final attention = AdminAttention(
      pendingPayments: _previewClear ? 0 : source.pendingPayments,
      placementDisputes: _previewClear ? 0 : source.placementDisputes,
      suspendedUsers: _previewClear ? 0 : source.suspendedUsers,
      stuckGigs: _previewClear ? 0 : source.stuckGigs,
      overduePayments: _previewClear ? 0 : source.overduePayments,
      oldestPendingPayer: _previewClear ? '' : source.oldestPendingPayer,
      oldestPendingItem: _previewClear ? '' : source.oldestPendingItem,
      oldestPendingHours: _previewClear ? 0 : source.oldestPendingHours,
    );
    final total = attention.pendingPayments +
        attention.placementDisputes +
        attention.suspendedUsers +
        attention.stuckGigs;
    final growth = data.growth;
    final otherUsers = math.max(
      0,
      growth.users - growth.musicians - growth.clients,
    );

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AttentionPanel(
          attention: attention,
          onPayments: () => context.go('/admin/payments'),
          onDisputes: () => context.go('/admin/recruitment'),
          onSuspended: () => context.go('/admin/users'),
        ),
        SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth >= 600 ? 4 : c.maxWidth >= 420 ? 2 : 1;
            const gap = 12.0;
            final width = (c.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                SizedBox(
                  width: width,
                  child: _StatCard(
                    label: 'Verified revenue',
                    value: adminMoney(growth.verifiedRevenue),
                    sub: 'Pending ${adminMoney(growth.pendingRevenue)}',
                    accent: true,
                    series: _trendSeries(
                      double.tryParse(growth.verifiedRevenue) ?? 0,
                      3,
                    ),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _StatCard(
                    label: 'Users',
                    value: '${growth.users}',
                    sub:
                        '${growth.musicians} musicians · ${growth.clients} venues · $otherUsers others',
                    series: _trendSeries(growth.users.toDouble(), 5),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _StatCard(
                    label: 'Open gigs',
                    value: '${growth.openGigs}',
                    sub: '+${growth.newGigsWeek} new this week',
                    series: _trendSeries(growth.openGigs.toDouble(), 8),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _StatCard(
                    label: 'Bookings this month',
                    value: '${growth.monthlyBookings}',
                    sub: 'Confirmed bookings',
                    series: _trendSeries(
                      growth.monthlyBookings.toDouble(),
                      11,
                    ),
                    amber: true,
                  ),
                ),
              ],
            );
          },
        ),
        SizedBox(height: 14),
        _ActivityPanel(activity: data.activity),
      ],
    );

    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RoutinePanel(
          routine: _routine,
          onToggle: (index) => setState(() => _routine[index] = !_routine[index]),
        ),
        SizedBox(height: 14),
        _RecentActivityPanel(activity: data.recentActivity),
      ],
    );

    final greeting = _greeting();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _Header(total: total, attention: attention, greeting: greeting)),
              SizedBox(width: 18),
              _HeaderActions(
                previewClear: _previewClear,
                onPreview: () => setState(() => _previewClear = !_previewClear),
                onRefresh: () => ref.invalidate(adminOverviewProvider),
                compact: false,
              ),
            ],
          )
        else ...[
          _Header(total: total, attention: attention, greeting: greeting),
          SizedBox(height: 12),
          _HeaderActions(
            previewClear: _previewClear,
            onPreview: () => setState(() => _previewClear = !_previewClear),
            onRefresh: () => ref.invalidate(adminOverviewProvider),
            compact: true,
          ),
        ],
        if (_previewClear) ...[
          SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AdminColors.accentSoft,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AdminColors.accent.withValues(alpha: 0.3)),
            ),
            child: Text(
              'Previewing an all-clear queue. Counts are hidden until you exit preview.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                color: AdminColors.accent,
              ),
            ),
          ),
        ],
        SizedBox(height: 18),
        if (twoColumn)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: left),
              SizedBox(width: 14),
              SizedBox(width: 320, child: right),
            ],
          )
        else ...[
          left,
          SizedBox(height: 14),
          right,
        ],
      ],
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning, Admin';
    if (hour < 18) return 'Good afternoon, Admin';
    return 'Good evening, Admin';
  }
}

class _Header extends StatelessWidget {
  final int total;
  final AdminAttention attention;
  final String greeting;

  const _Header({
    required this.total,
    required this.attention,
    required this.greeting,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = total == 0
        ? 'The queues are clear right now.'
        : attention.overduePayments > 0
            ? '$total items need you, starting with ${attention.overduePayments} payment${attention.overduePayments == 1 ? '' : 's'} over 24 hours old.'
            : '$total items need you. Start with the payment queue.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 30,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.1,
            height: 1.1,
          ),
        ),
        SizedBox(height: 6),
        Text(
          subtitle,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            height: 1.5,
            color: AdminColors.muted,
          ),
        ),
      ],
    );
  }
}

class _HeaderActions extends StatelessWidget {
  final bool previewClear;
  final VoidCallback onPreview;
  final VoidCallback onRefresh;
  final bool compact;

  const _HeaderActions({
    required this.previewClear,
    required this.onPreview,
    required this.onRefresh,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: AdminColors.panel,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminColors.border),
          ),
          child: Text(
            'Sample trend data',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              color: AdminColors.muted2,
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: onPreview,
          icon: Icon(
            previewClear ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 15,
          ),
          label: Text(previewClear ? 'Exit preview' : 'Preview all clear'),
        ),
        OutlinedButton.icon(
          onPressed: onRefresh,
          icon: Icon(Icons.refresh, size: 15),
          label: Text('Refresh'),
        ),
      ],
    );
  }
}

class _AttentionPanel extends StatelessWidget {
  final AdminAttention attention;
  final VoidCallback onPayments;
  final VoidCallback onDisputes;
  final VoidCallback onSuspended;

  const _AttentionPanel({
    required this.attention,
    required this.onPayments,
    required this.onDisputes,
    required this.onSuspended,
  });

  @override
  Widget build(BuildContext context) {
    final total = attention.pendingPayments +
        attention.placementDisputes +
        attention.suspendedUsers +
        attention.stuckGigs;
    final rows = [
      _AttentionRow(
        icon: Icons.receipt_long_outlined,
        title: 'Payments to verify',
        subtitle: 'Check each manual reference, then verify or reject',
        count: attention.pendingPayments,
        tone: AdminColors.amber,
        onTap: onPayments,
      ),
      _AttentionRow(
        icon: Icons.gavel_outlined,
        title: 'Placement disputes',
        subtitle: 'Recruitment fees that need a decision',
        count: attention.placementDisputes,
        tone: AdminColors.red,
        onTap: onDisputes,
      ),
      _AttentionRow(
        icon: Icons.person_off_outlined,
        title: 'Suspended users',
        subtitle: 'Accounts currently locked out',
        count: attention.suspendedUsers,
        tone: AdminColors.muted,
        onTap: onSuspended,
      ),
      _AttentionRow(
        icon: Icons.timer_outlined,
        title: 'Gigs with no applicants',
        subtitle: 'Open for 7 days or more',
        count: attention.stuckGigs,
        tone: AdminColors.amber,
        onTap: null,
      ),
    ];
    return AdminPanel(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Needs your attention',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Spacer(),
              Text(
                '$total open',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10.5,
                  color: AdminColors.muted2,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i != rows.length - 1)
              Divider(height: 1, color: AdminColors.borderSoft),
          ],
        ],
      ),
    );
  }
}

class _AttentionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int count;
  final Color tone;
  final VoidCallback? onTap;

  const _AttentionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.tone,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: tone.withValues(alpha: 0.22)),
              ),
              child: Icon(icon, size: 17, color: tone),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      color: AdminColors.muted2,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 10),
            _AnimatedCount(
              value: count,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: count > 0 ? tone : AdminColors.muted2,
              ),
            ),
            if (onTap != null)
              Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: AdminColors.muted2,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedCount extends StatelessWidget {
  final int value;
  final TextStyle style;

  const _AnimatedCount({required this.value, required this.style});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('${v.round()}', style: style),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final List<double> series;
  final bool accent;
  final bool amber;

  const _StatCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.series,
    this.accent = false,
    this.amber = false,
  });

  @override
  Widget build(BuildContext context) {
    final tone = accent
        ? AdminColors.accent
        : amber
            ? AdminColors.amber
            : AdminColors.accent;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
      decoration: BoxDecoration(
        color: accent
            ? AdminColors.accent.withValues(alpha: 0.06)
            : AdminColors.panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accent
              ? AdminColors.accent.withValues(alpha: 0.25)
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
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AdminColors.muted,
            ),
          ),
          SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 23,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: tone,
            ),
          ),
          SizedBox(height: 1),
          Text(
            sub,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 9.5,
              height: 1.35,
              color: AdminColors.muted2,
            ),
          ),
          SizedBox(height: 8),
          SizedBox(
            height: 28,
            width: double.infinity,
            child: _Sparkline(series: series, color: tone),
          ),
        ],
      ),
    );
  }
}

class _Sparkline extends StatelessWidget {
  final List<double> series;
  final Color color;

  const _Sparkline({required this.series, required this.color});

  @override
  Widget build(BuildContext context) {
    if (series.length < 2) return const SizedBox.shrink();
    return TweenAnimationBuilder<double>(
      key: ValueKey(series.hashCode),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => CustomPaint(
        painter: _SparkPainter(series: series, color: color, progress: t),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> series;
  final Color color;
  final double progress;

  const _SparkPainter({
    required this.series,
    required this.color,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final maxV = series.reduce(math.max);
    final minV = series.reduce(math.min);
    final range = math.max(1.0, maxV - minV);
    final points = <Offset>[];
    for (var i = 0; i < series.length; i++) {
      final x = size.width * i / (series.length - 1);
      final y = size.height - ((series[i] - minV) / range) * (size.height - 4) - 2;
      points.add(Offset(x, y));
    }
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()..color = color.withValues(alpha: 0.08),
    );
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final drawPath = metrics.first.extractPath(
      0,
      metrics.first.length * progress.clamp(0.0, 1.0),
    );
    canvas.drawPath(
      drawPath,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) =>
      old.progress != progress || old.series != series || old.color != color;
}

class _ActivityPanel extends StatelessWidget {
  final List<AdminActivityPoint> activity;

  const _ActivityPanel({required this.activity});

  @override
  Widget build(BuildContext context) {
    return AdminPanel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Marketplace activity',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Spacer(),
              _LegendDot(color: AdminColors.accent, label: 'Sign-ups'),
              SizedBox(width: 12),
              _LegendDot(color: AdminColors.amber, label: 'Bookings'),
            ],
          ),
          SizedBox(height: 10),
          SizedBox(
            height: 230,
            child: _ActivityChart(activity: activity),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 9.5,
            color: AdminColors.muted2,
          ),
        ),
      ],
    );
  }
}

class _ActivityChart extends StatefulWidget {
  final List<AdminActivityPoint> activity;

  const _ActivityChart({required this.activity});

  @override
  State<_ActivityChart> createState() => _ActivityChartState();
}

class _ActivityChartState extends State<_ActivityChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<AdminActivityPoint> _last;

  @override
  void initState() {
    super.initState();
    _last = widget.activity;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant _ActivityChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(_last, widget.activity)) {
      _last = widget.activity;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.activity.length < 2) {
      return Center(
        child: Text(
          'Not enough activity to chart yet.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            color: AdminColors.muted2,
          ),
        ),
      );
    }
    final first = widget.activity.first.date;
    final middle = widget.activity[widget.activity.length ~/ 2].date;
    final last = widget.activity.last.date;
    return Column(
      children: [
        Expanded(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              painter: _ActivityPainter(
                points: widget.activity,
                progress: Curves.easeOutCubic.transform(_controller.value),
              ),
              size: Size.infinite,
            ),
          ),
        ),
        SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _DateLabel(first),
            _DateLabel(middle),
            _DateLabel(last),
          ],
        ),
      ],
    );
  }
}

class _DateLabel extends StatelessWidget {
  final DateTime date;

  const _DateLabel(this.date);

  @override
  Widget build(BuildContext context) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return Text(
      '${months[date.month - 1]} ${date.day}',
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 9.5,
        color: AdminColors.muted2,
      ),
    );
  }
}

class _ActivityPainter extends CustomPainter {
  final List<AdminActivityPoint> points;
  final double progress;

  const _ActivityPainter({required this.points, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    const left = 4.0;
    const right = 4.0;
    const top = 6.0;
    const bottom = 6.0;
    final chart = Rect.fromLTRB(left, top, size.width - right, size.height - bottom);
    final maxV = math.max(
      1,
      points.fold<int>(
        0,
        (m, p) => math.max(m, math.max(p.signups, p.bookings)),
      ),
    );
    final gridPaint = Paint()
      ..color = AdminColors.border.withValues(alpha: 0.55)
      ..strokeWidth = 0.7;
    for (var i = 1; i < 4; i++) {
      final y = chart.top + chart.height * i / 4;
      _dashedLine(canvas, Offset(chart.left, y), Offset(chart.right, y), gridPaint);
    }

    List<Offset> pathFor(int Function(AdminActivityPoint) value) {
      final result = <Offset>[];
      for (var i = 0; i < points.length; i++) {
        final x = chart.left + chart.width * i / (points.length - 1);
        final y = chart.bottom - (value(points[i]) / maxV) * chart.height;
        result.add(Offset(x, y));
      }
      return result;
    }

    final signups = pathFor((p) => p.signups);
    final bookings = pathFor((p) => p.bookings);

    _drawSeries(canvas, signups, AdminColors.accent, chart, fill: true);
    _drawSeries(canvas, bookings, AdminColors.amber, chart, fill: false);
  }

  void _drawSeries(
    Canvas canvas,
    List<Offset> points,
    Color color,
    Rect chart, {
    required bool fill,
  }) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    if (fill) {
      final fillPath = Path.from(path)
        ..lineTo(points.last.dx, chart.bottom)
        ..lineTo(points.first.dx, chart.bottom)
        ..close();
      canvas.drawPath(
        fillPath,
        Paint()..color = color.withValues(alpha: 0.07),
      );
    }
    final metric = path.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0));
    canvas.drawPath(
      drawn,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 4.0;
    const gap = 5.0;
    final distance = (b - a).distance;
    final direction = (b - a) / distance;
    var travelled = 0.0;
    while (travelled < distance) {
      final next = math.min(travelled + dash, distance);
      canvas.drawLine(a + direction * travelled, a + direction * next, paint);
      travelled = next + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _ActivityPainter old) =>
      old.progress != progress || old.points != points;
}

class _RoutinePanel extends StatelessWidget {
  final List<bool> routine;
  final ValueChanged<int> onToggle;

  const _RoutinePanel({required this.routine, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final done = routine.where((v) => v).length;
    final progress = done / 4;
    const titles = [
      'Clear the payment queue',
      'Review disputes and reports',
      'Check suspended accounts',
      'Scan gigs with no applicants',
    ];
    const subs = [
      'Verify or reject every pending reference',
      'Placement fees, flagged gigs and reviews',
      'Reinstate anyone cleared after review',
      'Message the venue or feature the gig',
    ];
    return AdminPanel(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Today's routine",
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 54,
                height: 54,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: Duration(milliseconds: 550),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: value,
                        strokeWidth: 4,
                        backgroundColor: AdminColors.border,
                        color: AdminColors.accent,
                      ),
                      Center(
                        child: Text(
                          '$done/4',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AdminColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$done of 4 done',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'About 15 minutes',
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
          SizedBox(height: 8),
          for (var i = 0; i < routine.length; i++)
            InkWell(
              onTap: () => onToggle(i),
              borderRadius: BorderRadius.circular(7),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: Duration(milliseconds: 180),
                      width: 18,
                      height: 18,
                      margin: const EdgeInsets.only(top: 1),
                      decoration: BoxDecoration(
                        color: routine[i] ? AdminColors.accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: routine[i]
                              ? AdminColors.accent
                              : AdminColors.muted2,
                        ),
                      ),
                      child: routine[i]
                          ? Icon(
                              Icons.check,
                              size: 13,
                              color: AdminColors.accentInk,
                            )
                          : null,
                    ),
                    SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titles[i],
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: routine[i]
                                  ? AdminColors.muted
                                  : AdminColors.text,
                              decoration: routine[i]
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          SizedBox(height: 1),
                          Text(
                            subs[i],
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 9.5,
                              height: 1.35,
                              color: AdminColors.muted2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecentActivityPanel extends StatelessWidget {
  final List<AdminActivity> activity;

  const _RecentActivityPanel({required this.activity});

  @override
  Widget build(BuildContext context) {
    final items = activity.take(3).toList();
    return AdminPanel(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent admin activity',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 12),
          if (items.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No admin actions yet. Verify a payment or suspend a user to start the log.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10.5,
                  height: 1.5,
                  color: AdminColors.muted2,
                ),
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              _RecentItem(activity: items[i]),
              if (i != items.length - 1) SizedBox(height: 12),
            ],
          SizedBox(height: 10),
          InkWell(
            onTap: () => context.go('/admin/audit'),
            child: Text(
              'Open audit log →',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AdminColors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentItem extends StatelessWidget {
  final AdminActivity activity;

  const _RecentItem({required this.activity});

  @override
  Widget build(BuildContext context) {
    final color = switch (activity.action) {
      'payment_verified' => AdminColors.accent,
      'payment_rejected' || 'user_suspended' => AdminColors.red,
      'payment_verified ' => AdminColors.accent,
      _ => AdminColors.amber,
    };
    final title = activity.summary.isEmpty
        ? activity.action.replaceAll('_', ' ')
        : activity.summary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
        ),
        SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 2),
              Text(
                '${activity.adminName} · ${adminAgo(activity.createdAt)}',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9.5,
                  color: AdminColors.muted2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

List<double> _trendSeries(double end, int seed) {
  const length = 22;
  final safeEnd = math.max(1.0, end);
  return [
    for (var i = 0; i < length; i++)
      (safeEnd *
              (0.36 +
                  0.12 * math.sin((i + seed) / 2.1) +
                  0.06 * math.cos((i + seed) / 1.3) +
                  0.42 * i / (length - 1)))
          .clamp(0.0, safeEnd * 1.05),
  ];
}
