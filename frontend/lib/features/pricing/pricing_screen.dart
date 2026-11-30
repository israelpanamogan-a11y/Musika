import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/pricing_config.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/musika_motion.dart';
import '../../core/widgets/page_head.dart';
import '../../core/widgets/pricing_widgets.dart';

/// The Year-1 pricing page. Informational only — the prototype never charges.
class PricingScreen extends StatelessWidget {
  const PricingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return pagePadding(
      maxWidth: 1180,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHead(
            eyebrow: 'Year 1 pricing',
            title: 'Free for musicians. Venues pay only when they hire.',
            subtitle: 'No payments are processed in this academic prototype. Every price below is a proposed Year-1 price in Philippine pesos (₱).',
            titleSize: 44,
            padding: EdgeInsets.only(bottom: 20),
          ),
          const AcademicPriceNotice(),
          const SizedBox(height: 32),

          // --- Year 1 timeline ---------------------------------------------
          const _SectionTitle('Year 1 timeline'),
          const SizedBox(height: 14),
          const _Timeline(),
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
                description: 'Musicians keep 100% of the agreed gig fee. No commission, no booking fee, no subscription required.',
                features: const [
                  'Browse and apply to gigs',
                  'Accept or decline invites',
                  'Public profile, reviews and demo link',
                  'No booking fee in Year 1',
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
                title: 'Founding Venue Pass',
                price: '₱299',
                cadence: 'one-time, Months 1–2',
                description: 'An optional early-venue package. Limited to the founding pilot.',
                features: const [
                  'Founding venue badge',
                  '2 free 7-day boosts (worth ₱398)',
                  'Priority onboarding support',
                  'No obligation to buy',
                ],
                actionLabel: 'Post a gig',
                onAction: () => context.go('/gigs/new'),
                badge: 'Months 1–2',
                highlighted: true,
              ),
              _PlanCard(
                title: 'Boost — 7 days',
                price: '₱199',
                cadence: 'per gig',
                description: 'Pin a gig to the top of the board for a week.',
                features: const [
                  '7-day pinned placement',
                  'Zero applications in 7 days means a free extra week',
                ],
                actionLabel: 'Manage my gigs',
                onAction: () => context.go('/gigs/mine'),
                badge: 'From Month 3',
              ),
              _PlanCard(
                title: 'Boost — 30 days',
                price: '₱499',
                cadence: 'per gig',
                description: 'A month pinned plus a genre highlight.',
                features: const [
                  '30-day pinned placement',
                  'Genre highlight included',
                  'Same free-extension rule applies',
                ],
                actionLabel: 'Manage my gigs',
                onAction: () => context.go('/gigs/mine'),
                badge: 'From Month 3',
              ),
              _PlanCard(
                title: 'Genre spotlight',
                price: '₱299',
                cadence: 'per gig',
                description: 'Put a gig in front of a specific genre audience.',
                features: const [
                  'Featured in the chosen genre row',
                  'Good for niche acts and unusual line-ups',
                ],
                actionLabel: 'Manage my gigs',
                onAction: () => context.go('/gigs/mine'),
                badge: 'From Month 3',
              ),
              _PlanCard(
                title: 'Booking success fee',
                price: '3%',
                cadence: 'min ₱100 · max ₱500',
                description: 'Paid by the venue only when a booking is confirmed. Refunded if the gig is cancelled.',
                features: const [
                  '3% of the gig budget',
                  'Minimum ₱100, maximum ₱500',
                  'Example: ₱6,000 gig → ₱180 fee',
                  'Musicians pay nothing in Year 1',
                ],
                actionLabel: 'Post a gig',
                onAction: () => context.go('/gigs/new'),
                badge: 'From Month 6',
              ),
            ],
          ),
          const SizedBox(height: 36),

          // --- fair for both sides -----------------------------------------
          const _SectionTitle('Fair for both sides'),
          const SizedBox(height: 14),
          const _FairPanel(),
          const SizedBox(height: 36),

          // --- calculator ---------------------------------------------------
          const _SectionTitle('Booking fee calculator'),
          const SizedBox(height: 14),
          const _FeeCalculator(),
          const SizedBox(height: 36),

          // --- optional plans ----------------------------------------------
          const _SectionTitle('Optional plans — only after repeat usage'),
          const SizedBox(height: 14),
          _CardGrid(
            cards: [
              _PlanCard(
                title: 'Musician Pro',
                price: '₱99',
                cadence: 'per month, later',
                description: 'For musicians who want more visibility.',
                features: const [
                  'Highlighted profile',
                  'Directory priority',
                  'Extra demo slots',
                ],
                actionLabel: 'Browse musicians',
                onAction: () => context.go('/musicians'),
                badge: 'Later',
              ),
              _PlanCard(
                title: 'Venue Starter',
                price: '₱499',
                cadence: 'per month, later',
                description: 'For venues posting 3+ gigs a month.',
                features: const [
                  'Up to 5 active gig posts',
                  'Applicant management',
                  'Standard support',
                ],
                actionLabel: 'Post a gig',
                onAction: () => context.go('/gigs/new'),
                badge: 'Later',
              ),
              _PlanCard(
                title: 'Venue Pro',
                price: '₱999',
                cadence: 'per month, later',
                description: 'For busy venues that hire every week.',
                features: const [
                  'Unlimited gig posting',
                  'Applicant management',
                  'Repeat-hiring tools',
                ],
                actionLabel: 'Post a gig',
                onAction: () => context.go('/gigs/new'),
                badge: 'Later',
              ),
              _PlanCard(
                title: 'Recruiter',
                price: '₱799',
                cadence: 'per month, later',
                description: 'For labels and producers who invite often.',
                features: const [
                  'Unlimited invites during the pilot',
                  'Invite and applicant management',
                  'Repeat-hiring tools',
                ],
                actionLabel: 'Browse musicians',
                onAction: () => context.go('/musicians'),
                badge: 'Later',
              ),
            ],
          ),
          const SizedBox(height: 36),

          // --- later --------------------------------------------------------
          const _SectionTitle('Later — in-app payment'),
          const SizedBox(height: 14),
          const _LaterPanel(),
          const SizedBox(height: 36),

          // --- how the fee works -------------------------------------------
          const _SectionTitle('How the booking fee works'),
          const SizedBox(height: 14),
          const _FeeSteps(),
          const SizedBox(height: 22),
          const AcademicPriceNotice(compact: true),
        ],
      ),
    );
  }
}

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

class _Timeline extends StatelessWidget {
  const _Timeline();

  static const _stages = [
    (
      'Pilot',
      'Months 1–2',
      'Free for everyone. Optional Founding Venue Pass at ₱299.',
    ),
    (
      'Boosts',
      'From Month 3',
      '₱199 for 7 days, ₱499 for 30 days, ₱299 for a genre spotlight.',
    ),
    (
      'Booking fee',
      'From Month 6',
      '3% of the budget, ₱100–₱500, paid by the venue only.',
    ),
    (
      'Plans',
      'After repeat usage',
      'Musician Pro and venue/recruiter plans, launched only when usage repeats.',
    ),
    (
      'Later',
      'About 50+ bookings/month',
      'In-app payment: 3% venue + 2% musician; first 3 musician gigs free.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 1000 ? 5 : (c.maxWidth >= 700 ? 3 : 1);
        final spacing = 14.0;
        final width = (c.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < _stages.length; i++)
              SizedBox(
                width: width,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: MusikaColors.panel,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: MusikaColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i + 1}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: MusikaColors.accent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _stages[i].$1,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: MusikaColors.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _stages[i].$2,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: MusikaColors.muted2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _stages[i].$3,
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
              ),
          ],
        );
      },
    );
  }
}

class _FairPanel extends StatelessWidget {
  const _FairPanel();

  @override
  Widget build(BuildContext context) {
    const musician = _FairCell(
      icon: Icons.music_note_outlined,
      title: 'Musician receives',
      amount: '₱6,000',
      detail: 'Keeps 100% of the agreed gig fee in Year 1.',
    );
    const venue = _FairCell(
      icon: Icons.storefront_outlined,
      title: 'Venue pays',
      amount: '₱6,000 + ₱180',
      detail: 'Gig budget plus the 3% booking fee. Total ₱6,180.',
    );

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 640) {
          return const Column(
            children: [musician, SizedBox(height: 14), venue],
          );
        }
        return const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: musician),
            SizedBox(width: 16),
            Expanded(child: venue),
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

class _FeeCalculator extends StatefulWidget {
  const _FeeCalculator();

  @override
  State<_FeeCalculator> createState() => _FeeCalculatorState();
}

class _FeeCalculatorState extends State<_FeeCalculator> {
  final _budget = TextEditingController(
    text: '${PricingConfig.exampleGigBudget}',
  );
  String? _error;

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
    final budget = _value;
    final fee = budget == null ? null : bookingFee(budget);
    final total = budget == null ? null : venueTotal(budget);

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
              hintText: '6000',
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
                      label: 'Booking fee',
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
          const Text(
            'The fee is paid by the venue only. Musicians keep 100% of the agreed fee in Year 1.',
            style: TextStyle(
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
  const _LaterPanel();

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
          const Text(
            'Not launched. A later phase, after about 50+ bookings a month.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 1.5,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: const [
              _FeatureChip('3% from the venue'),
              _FeatureChip('2% from the musician'),
              _FeatureChip('First 3 musician gigs free'),
              _FeatureChip('Held until the gig is complete'),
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
  const _FeeSteps();

  static const _steps = [
    (
      '1',
      'Venue posts a gig',
      'Posting is free. No fee is charged at this point.',
    ),
    (
      '2',
      'Venue confirms a booking',
      'The fee is calculated: 3% of the budget, clamped to ₱100–₱500.',
    ),
    (
      '3',
      'Gig is cancelled',
      'The proposed fee is refunded. Musicians never pay it.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 760 ? 3 : 1;
        final spacing = 16.0;
        final width = (c.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final step in _steps)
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
