import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/api/monetization.dart';
import '../../core/config/pricing_config.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/musika_motion.dart';
import '../../core/widgets/page_head.dart';
import '../../core/widgets/pricing_widgets.dart';

/// The phased Year-1 pricing page. Informational only — no money is handled.
class PricingScreen extends ConsumerWidget {
  const PricingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status =
        ref.watch(monetizationProvider).valueOrNull ??
        MonetizationStatus.defaults();
    final fee = status.bookingFee;

    Future<void> requestMembership(String planCode, String planName, String price) async {
      final user = ref.read(authProvider).valueOrNull?.user;
      if (user == null) {
        context.go('/login');
        return;
      }
      final reference = TextEditingController();
      final submitted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: MusikaColors.panel,
          title: Text('Request $planName'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Send $price via GCash to 0917 000 0000 (Musika Demo), then enter the reference. The plan activates after an admin verifies it.',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  height: 1.5,
                  color: MusikaColors.muted,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reference,
                decoration: const InputDecoration(
                  labelText: 'GCash / bank reference',
                  hintText: 'e.g. GC-8841-2207',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (reference.text.trim().isEmpty) return;
                Navigator.pop(context, true);
              },
              child: const Text('Submit payment'),
            ),
          ],
        ),
      );
      if (submitted != true) {
        reference.dispose();
        return;
      }
      try {
        await ref.read(dioProvider).post(
          '/membership/request',
          data: {
            'plan_code': planCode,
            'payment_reference': reference.text.trim(),
          },
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '$planName payment submitted. Waiting for admin verification.',
              ),
            ),
          );
        }
      } on DioException catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(parseDioError(e).message)),
          );
        }
      } finally {
        reference.dispose();
      }
    }

    return pagePadding(
      maxWidth: 1180,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHead(
            eyebrow: 'Year 1 · Phase ${status.currentPhase}',
            title: 'Free to grow. Paid features arrive in phases.',
            subtitle:
                'Musicians and venues keep free access in Phase 1. Optional promotions, '
                'venue booking fees, subscriptions and payments switch on only when their '
                'phase is ready. No payments are processed in this prototype.',
            titleSize: 44,
            padding: const EdgeInsets.only(bottom: 20),
          ),
          const AcademicPriceNotice(),
          const SizedBox(height: 32),

          // --- roadmap ------------------------------------------------------
          const _SectionTitle('Monetization roadmap'),
          const SizedBox(height: 14),
          _PhaseTimeline(phases: status.phases),
          const SizedBox(height: 36),

          // --- musicians ----------------------------------------------------
          const _SectionTitle('For musicians'),
          const SizedBox(height: 14),
          _CardGrid(
            cards: [
              _PlanCard(
                title: 'Musician account',
                price: '₱0',
                cadence: 'Year 1 — always free',
                description:
                    'Musicians keep 100% of the agreed gig fee. No mandatory subscription, '
                    'no application fee, and no booking fee deducted from their pay.',
                features: const [
                  'Browse and apply to gigs',
                  'Accept or decline invites',
                  'Public profile, reviews and demo link',
                  'No mandatory subscription',
                ],
                actionLabel: 'Join as a musician',
                onAction: () => context.go('/signup'),
                badge: 'Always free',
                highlighted: true,
              ),
            ],
          ),
          const SizedBox(height: 36),

          // --- venues -------------------------------------------------------
          const _SectionTitle('For venues and organisers'),
          const SizedBox(height: 14),
          _CardGrid(
            cards: [
              _PlanCard(
                title: 'Free Venue Account',
                price: '₱0',
                cadence: 'always available',
                description:
                    'Register, build your venue profile and receive applications without a pass.',
                features: const [
                  'Create and maintain your venue profile',
                  'Up to 2 standard gig postings per month',
                  'Receive applications and manage booking inquiries',
                  'No booking fee while Phase 1 is active',
                ],
                actionLabel: 'Post a gig',
                onAction: () => context.go('/gigs/new'),
                badge: 'Free',
              ),
              _PlanCard(
                title: 'Founding Venue Pass',
                price: '₱${PricingConfig.foundingVenuePass}',
                cadence: '30 days, renew after',
                description:
                    'A simulated 30-day membership. No payment is processed in this prototype.',
                features: const [
                  'Unlimited standard gig postings',
                  'Edit, manage and monitor every listing',
                  'All basic venue features and membership extras',
                  'Renew after 30 days to keep the pass benefits',
                ],
                actionLabel: 'Manage membership',
                onAction: () => context.go('/dashboard'),
                badge: '30-day pass',
                highlighted: true,
              ),
              for (final item in status.promotions.items)
                _PlanCard(
                  title: item.name,
                  price: formatPeso(item.price),
                  cadence: '${item.durationDays} days · per gig',
                  description: item.benefits,
                  features: const [
                    'Optional promotion, separate from standard posting',
                    'Does not replace or upgrade a membership',
                    'Price, duration and benefits shown before purchase',
                  ],
                  actionLabel: 'Manage my gigs',
                  onAction: () => context.go('/gigs/mine'),
                  badge: status.promotions.active ? 'Phase 2 active' : 'Phase 2 planned',
                ),
              _PlanCard(
                title: 'Venue booking fee',
                price: '${_percent(fee.percent)}%',
                cadence: fee.enabled
                    ? 'active · venue only'
                    : 'proposed · venue only',
                description:
                    'Phase 3 introduces a ${PricingConfig.phase3BookingFeePercent}% fee on successfully confirmed bookings. '
                    'The venue pays it on top; the musician receives 100%.',
                features: [
                  '${PricingConfig.phase3BookingFeePercent}% of the agreed gig budget',
                  'Confirmed bookings only',
                  'No charge for applications or unsuccessful bookings',
                  'Calculated automatically; not manually editable',
                ],
                actionLabel: 'Post a gig',
                onAction: () => context.go('/gigs/new'),
                badge: fee.enabled ? 'Phase 3 active' : 'Phase 3 off',
              ),
            ],
          ),
          const SizedBox(height: 36),

          // --- fair for both sides -----------------------------------------
          const _SectionTitle('Fair for both sides'),
          const SizedBox(height: 14),
          _FairPanel(status: status),
          const SizedBox(height: 36),

          // --- calculator ---------------------------------------------------
          const _SectionTitle('Booking fee calculator'),
          const SizedBox(height: 14),
          const _FeeCalculator(),
          const SizedBox(height: 36),

          // --- subscriptions -----------------------------------------------
          const _SectionTitle('Phase 4 — memberships'),
          const SizedBox(height: 14),
          _CardGrid(
            cards: [
              for (final plan in status.subscriptions.plans)
                _PlanCard(
                  title: plan.name,
                  price: formatPeso(plan.price),
                  cadence: '${plan.billingPeriod} · manual verification',
                  description:
                      '${plan.renewalTerms} Payment is submitted manually and activates after an admin verifies the reference.',
                  features: plan.features,
                  actionLabel: 'Request plan',
                  onAction: () => requestMembership(
                    switch (plan.key) {
                      'musician_pro' => 'musician_pro',
                      'venue_pro' => 'venue_pro',
                      'recruiter' => 'recruiter_pro',
                      _ => plan.key,
                    },
                    plan.name,
                    formatPeso(plan.price),
                  ),
                  badge: 'Manual verification',
                ),
            ],
          ),
          const SizedBox(height: 36),

          // --- later --------------------------------------------------------
          const _SectionTitle('Phase 5 — integrated payments and commissions'),
          const SizedBox(height: 14),
          _LaterPanel(status: status),
          const SizedBox(height: 36),

          // --- how the fee works -------------------------------------------
          const _SectionTitle('How the booking fee works'),
          const SizedBox(height: 14),
          _FeeSteps(feeActive: fee.enabled),
          const SizedBox(height: 22),
          const AcademicPriceNotice(compact: true),
        ],
      ),
    );
  }
}

String _percent(double value) =>
    value % 1 == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(1);

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontFamily: 'Inter',
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.4,
      color: MusikaColors.muted2,
    ),
  );
}

/// Lays cards out in one, two, or three columns depending on width.
class _CardGrid extends StatelessWidget {
  final List<Widget> cards;
  const _CardGrid({required this.cards});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 1000 ? 3 : (c.maxWidth >= 640 ? 2 : 1);
        final spacing = 18.0;
        final width = (c.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String title;
  final String price;
  final String cadence;
  final String description;
  final List<String> features;
  final String actionLabel;
  final VoidCallback onAction;
  final String badge;
  final bool highlighted;

  const _PlanCard({
    required this.title,
    required this.price,
    required this.cadence,
    required this.description,
    required this.features,
    required this.actionLabel,
    required this.onAction,
    required this.badge,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = highlighted
        ? MusikaColors.accent.withValues(alpha: 0.55)
        : MusikaColors.border;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: highlighted ? MusikaColors.accentSoft : MusikaColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: MusikaColors.text,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: highlighted ? MusikaColors.accent : MusikaColors.panel,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: highlighted
                        ? MusikaColors.accent
                        : MusikaColors.border,
                  ),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: highlighted
                        ? MusikaColors.accentInk
                        : MusikaColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                price,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  color: MusikaColors.text,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    cadence,
                    maxLines: 2,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: MusikaColors.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 1.5,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 16),
          for (final f in features)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 15,
                    color: MusikaColors.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      f,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        height: 1.45,
                        color: MusikaColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: HoverScale(
              child: highlighted
                  ? ElevatedButton(
                      onPressed: onAction,
                      child: Text(actionLabel),
                    )
                  : OutlinedButton(
                      onPressed: onAction,
                      child: Text(actionLabel),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhaseTimeline extends StatelessWidget {
  final List<MonetizationPhase> phases;
  const _PhaseTimeline({required this.phases});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 1000 ? 3 : (c.maxWidth >= 700 ? 3 : 1);
        final spacing = 14.0;
        final width = (c.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final phase in phases)
              SizedBox(
                width: width,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: MusikaColors.panel,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: phase.active
                          ? MusikaColors.accent.withValues(alpha: 0.45)
                          : MusikaColors.border,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${phase.phase}',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: MusikaColors.accent,
                            ),
                          ),
                          const Spacer(),
                          _PhaseBadge(status: phase.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        phase.name,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: MusikaColors.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        phase.timeline,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: MusikaColors.muted2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        phase.summary,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          height: 1.45,
                          color: MusikaColors.muted,
                        ),
                      ),
                      if (phase.activationCondition != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          phase.activationCondition!,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10.5,
                            height: 1.4,
                            color: MusikaColors.muted2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PhaseBadge extends StatelessWidget {
  final String status;
  const _PhaseBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final active = status == 'active';
    final available = status == 'available';
    final label = status == 'available' ? 'READY' : status.toUpperCase();
    final color = active || available ? MusikaColors.accent : MusikaColors.muted2;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: active ? MusikaColors.accentSoft : MusikaColors.bgSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active
              ? MusikaColors.accent.withValues(alpha: 0.4)
              : MusikaColors.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _FairPanel extends StatelessWidget {
  final MonetizationStatus status;
  const _FairPanel({required this.status});

  @override
  Widget build(BuildContext context) {
    final fee = status.bookingFee;
    final feeActive = fee.enabled;
    final currentFee = feeActive ? bookingFee(
      PricingConfig.exampleGigBudget,
      percent: fee.percent,
    ) : 0;
    final previewFee = bookingFee(
      PricingConfig.exampleGigBudget,
      percent: PricingConfig.phase3BookingFeePercent.toDouble(),
    );

    final musician = const _FairCell(
      icon: Icons.music_note_outlined,
      title: 'Musician receives',
      amount: '₱5,000',
      detail: 'Keeps 100% of the agreed gig fee in every phase.',
    );
    final currentVenue = _FairCell(
      icon: Icons.storefront_outlined,
      title: feeActive ? 'Venue pays now' : 'Venue pays in Phase 1',
      amount: feeActive
          ? '₱5,000 + ${formatPeso(currentFee)}'
          : '₱5,000',
      detail: feeActive
          ? 'Gig budget plus the active ${_percent(fee.percent)}% booking fee. '
              'Total ${formatPeso(PricingConfig.exampleGigBudget + currentFee)}.'
          : 'No booking fee while Phase 1 is active.',
    );
    final previewVenue = _FairCell(
      icon: Icons.trending_up_outlined,
      title: 'Phase 3 preview',
      amount: '₱5,000 + ${formatPeso(previewFee)}',
      detail:
          'When Phase 3 activates, the venue pays a ${PricingConfig.phase3BookingFeePercent}% fee on top. Total '
          '${formatPeso(PricingConfig.exampleGigBudget + previewFee)}.',
    );

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 900) {
          return Column(
            children: [
              musician,
              const SizedBox(height: 14),
              currentVenue,
              const SizedBox(height: 14),
              previewVenue,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: musician),
            const SizedBox(width: 16),
            Expanded(child: currentVenue),
            const SizedBox(width: 16),
            Expanded(child: previewVenue),
          ],
        );
      },
    );
  }
}

class _FairCell extends StatelessWidget {
  final IconData icon;
  final String title;
  final String amount;
  final String detail;

  const _FairCell({
    required this.icon,
    required this.title,
    required this.amount,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MusikaColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MusikaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: MusikaColors.accent),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            amount,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: MusikaColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            detail,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              height: 1.5,
              color: MusikaColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeeCalculator extends ConsumerStatefulWidget {
  const _FeeCalculator();

  @override
  ConsumerState<_FeeCalculator> createState() => _FeeCalculatorState();
}

class _FeeCalculatorState extends ConsumerState<_FeeCalculator> {
  final _budget = TextEditingController(
    text: '${PricingConfig.exampleGigBudget}',
  );
  String? _error;
  bool _preview = false;

  double? get _value {
    final raw = _budget.text.replaceAll(',', '').trim();
    if (raw.isEmpty) return null;
    final value = double.tryParse(raw);
    if (value == null || value < 0 || value > PricingConfig.maxBudget) {
      return null;
    }
    return value;
  }

  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    final raw = value.replaceAll(',', '').trim();
    final parsed = raw.isEmpty ? null : double.tryParse(raw);
    setState(() {
      if (raw.isEmpty) {
        _error = null;
      } else if (parsed == null ||
          parsed < 0 ||
          parsed > PricingConfig.maxBudget) {
        _error = 'Enter a number from ₱0 to ₱1,000,000.';
      } else {
        _error = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final status =
        ref.watch(monetizationProvider).valueOrNull ??
        MonetizationStatus.defaults();
    final feeActive = status.bookingFee.enabled;
    final useFee = feeActive || _preview;
    final percent = useFee
        ? (feeActive
              ? status.bookingFee.percent
              : PricingConfig.phase3BookingFeePercent.toDouble())
        : 0.0;
    final budget = _value;
    final fee = budget == null ? null : bookingFee(budget, percent: percent);
    final total = budget == null ? null : venueTotal(budget, percent: percent);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MusikaColors.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MusikaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (feeActive)
            Text(
              'Phase 3 is active: ${_percent(status.bookingFee.percent)}% venue '
              'booking fee applies to confirmed bookings.',
              key: const Key('pricingRate'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: MusikaColors.accent,
              ),
            )
          else ...[
            Text(
              'Current phase: no booking fee. Preview the proposed Phase 3 rate.',
              key: const Key('pricingRate'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: MusikaColors.muted,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  key: const Key('pricingTierCurrent'),
                  label: const Text('Current · 0%'),
                  selected: !_preview,
                  onSelected: (_) => setState(() => _preview = false),
                ),
                ChoiceChip(
                  key: const Key('pricingTierPhase3'),
                  label: Text(
                    'Preview Phase 3 · ${PricingConfig.phase3BookingFeePercent}%',
                  ),
                  selected: _preview,
                  onSelected: (_) => setState(() => _preview = true),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            key: const Key('pricingBudget'),
            controller: _budget,
            onChanged: _onChanged,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: InputDecoration(
              labelText: 'Gig budget (₱)',
              hintText: '5000',
              prefixText: '₱',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, c) {
              final columns = c.maxWidth >= 640 ? 3 : 1;
              final spacing = 12.0;
              final width = (c.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: width,
                    child: _CalcTile(
                      label: 'Booking fee (${_percent(percent)}%)',
                      value: fee == null ? '₱—' : formatPeso(fee),
                      valueKey: const Key('pricingFee'),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _CalcTile(
                      label: 'Venue pays in total',
                      value: total == null ? '₱—' : formatPeso(total),
                      valueKey: const Key('pricingVenueTotal'),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _CalcTile(
                      label: 'Musician receives',
                      value: budget == null ? '₱—' : formatPeso(budget),
                      valueKey: const Key('pricingMusicianReceives'),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Text(
            feeActive
                ? 'The fee is paid by the venue only, added on top, and musicians '
                    'keep 100% of the agreed fee.'
                : _preview
                    ? 'Preview only — Phase 3 is not active, so no fee is charged.'
                    : 'Phase 1 has no booking fee. Musicians keep 100% of the agreed fee.',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.5,
              color: MusikaColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _CalcTile extends StatelessWidget {
  final String label;
  final String value;
  final Key valueKey;

  const _CalcTile({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MusikaColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MusikaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            key: valueKey,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: MusikaColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _LaterPanel extends StatelessWidget {
  final MonetizationStatus status;
  const _LaterPanel({required this.status});

  @override
  Widget build(BuildContext context) {
    final payments = status.payments;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MusikaColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MusikaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            payments.enabled
                ? 'Payments are active.'
                : 'Not active. Requires ${payments.monthlyBookingTarget}+ successful '
                    'bookings per month and a secure payment integration.',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 1.5,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Current month: ${payments.monthlySuccessfulBookings} successful bookings · '
            'payment integration: ${payments.integrationReady ? 'ready' : 'not configured'}.',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.5,
              color: MusikaColors.muted2,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: const [
              _FeatureChip('Payment status and references'),
              _FeatureChip('Fees, payouts and refunds'),
              _FeatureChip('Venue payment summaries'),
              _FeatureChip('Commission structure to be defined'),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final String text;
  const _FeatureChip(this.text);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: MusikaColors.panel,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: MusikaColors.border),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        color: MusikaColors.text,
      ),
    ),
  );
}

class _FeeSteps extends StatelessWidget {
  final bool feeActive;
  const _FeeSteps({required this.feeActive});

  @override
  Widget build(BuildContext context) {
    final steps = [
      (
        '1',
        'Venue posts a gig',
        'Basic posting is free. A free account gets 2 standard postings a month; pass members get unlimited.',
      ),
      (
        '2',
        'Venue confirms a booking',
        feeActive
            ? 'The ${PricingConfig.phase3BookingFeePercent}% venue-only fee is calculated automatically and fixed for that booking.'
            : 'No fee is charged while Phase 3 is inactive. Applications and inquiries are free.',
      ),
      (
        '3',
        'Booking is cancelled',
        feeActive
            ? 'The venue fee is refunded. The musician is never charged or deducted.'
            : 'Musicians keep 100% of their agreed fee in every phase.',
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 760 ? 3 : 1;
        final spacing = 16.0;
        final width = (c.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final step in steps)
              SizedBox(
                width: width,
                child: Container(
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
                        step.$1,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: MusikaColors.accent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        step.$2,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: MusikaColors.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        step.$3,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          height: 1.5,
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
    );
  }
}
