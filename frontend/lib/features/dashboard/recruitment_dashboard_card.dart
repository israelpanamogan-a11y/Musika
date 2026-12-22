import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';

/// Compact recruiter placement summary plus client/musician confirmation prompts.
class RecruitmentDashboardCard extends StatelessWidget {
  final Dashboard dashboard;
  final String role;
  const RecruitmentDashboardCard({
    super.key,
    required this.dashboard,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    if (role == 'recruiter') return _recruiter(context);
    final pending = role == 'client'
        ? dashboard.get('recruitment_confirmations_pending') ?? 0
        : dashboard.get('recruitment_placements_pending') ?? 0;
    if (pending <= 0) return const SizedBox.shrink();
    return _shell(
      context,
      icon: role == 'client' ? Icons.fact_check_outlined : Icons.work_outline,
      title: role == 'client'
          ? '$pending hiring confirmation${pending == 1 ? '' : 's'} waiting'
          : '$pending recruitment offer${pending == 1 ? '' : 's'} waiting',
      detail: role == 'client'
          ? 'Confirm the selected musician to continue the placement.'
          : 'Review the offer and accept or decline.',
      button: role == 'client' ? 'Review confirmations' : 'Review offers',
    );
  }

  Widget _recruiter(BuildContext context) {
    final successful = dashboard.get('successful_placements') ?? 0;
    final pending = dashboard.get('pending_placements') ?? 0;
    final totalFees = dashboard.getD('recruitment_fees_total') ?? 0;
    final pendingFees = dashboard.getD('recruitment_fees_pending') ?? 0;
    final paidFees = dashboard.getD('recruitment_fees_paid') ?? 0;
    return _shell(
      context,
      icon: Icons.handshake_outlined,
      title: '$successful successful placement${successful == 1 ? '' : 's'}',
      detail:
          '$pending pending · ${formatPeso(totalFees)} fees recorded · '
          '${formatPeso(pendingFees)} pending · ${formatPeso(paidFees)} paid. '
          'The fixed fee is ₱175 per verified placement.',
      button: 'Open recruitment',
      key: const Key('recruitmentDashboardCard'),
    );
  }

  Widget _shell(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String detail,
    required String button,
    Key? key,
  }) {
    return Container(
      key: key,
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MusikaColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MusikaColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final copy = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: MusikaColors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: MusikaColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        height: 1.45,
                        color: MusikaColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
          final action = OutlinedButton(
            onPressed: () => context.go('/recruitment'),
            child: Text(button),
          );
          if (c.maxWidth < 700) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [copy, const SizedBox(height: 12), action],
            );
          }
          return Row(
            children: [
              Expanded(child: copy),
              const SizedBox(width: 16),
              action,
            ],
          );
        },
      ),
    );
  }
}
