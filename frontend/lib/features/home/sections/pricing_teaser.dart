import 'package:flutter/material.dart';

import '../../../core/config/pricing_config.dart';
import '../../../core/theme/musika_theme.dart';
import '../../../core/widgets/pricing_widgets.dart';

/// A short pricing strip on the homepage, linking to the full Pricing page.
class PricingTeaserBand extends StatelessWidget {
  final VoidCallback onSeePricing;
  const PricingTeaserBand({super.key, required this.onSeePricing});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: MusikaColors.bg,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 54, 28, 54),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: MusikaColors.panel,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: MusikaColors.border),
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  final copy = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Eyebrow('Year 1 pricing'),
                      const SizedBox(height: 10),
                      const Text(
                        'Free for musicians. Venues pay only when they hire.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: MusikaColors.text,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Phase 1: free access for musicians and venues · '
                        'Founding Venue Pass ₱${PricingConfig.foundingVenuePass} / '
                        '${PricingConfig.passDurationDays} days · '
                        'Boosts from ₱${PricingConfig.boost7Days} · '
                        'Phase 3 venue fee ${PricingConfig.phase3BookingFeePercent}% (phase-gated)',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          height: 1.5,
                          color: MusikaColors.muted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const AcademicPriceNotice(compact: true),
                    ],
                  );
                  final button = ElevatedButton(
                    onPressed: onSeePricing,
                    child: const Text('See pricing'),
                  );
                  if (c.maxWidth < 700) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [copy, const SizedBox(height: 18), button],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: copy),
                      const SizedBox(width: 24),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: button,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
