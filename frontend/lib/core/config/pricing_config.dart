/// Musika's phased Year-1 pricing model.
///
/// The system does NOT process or store money. Phase 1 is free access; later
/// phases are shown as planned and remain disabled until activated by an
/// administrator. The public API is the source of truth for live phase state.
library;

import 'dart:math' as math;

class PricingConfig {
  static const bool paymentsEnabled = false;

  static const String academicNotice =
      'Academic prototype. No payments are processed; prices and phases are proposed.';

  static const String currency = '₱';
  static const String freeForMusicians = 'Always free for musicians';
  static const String feePaidByVenue = 'paid by the venue';
  static const String year1 = 'Year 1';

  // Phase 3: 3% venue-only booking fee.
  static const double phase3BookingFeeRate = 0.03;
  static const int phase3BookingFeePercent = 3;

  // Free Venue Account allowance.
  static const int freeMonthlyPostings = 2;

  static const double maxBudget = 1000000;

  // Founding Venue Pass.
  static const int foundingVenuePass = 299;
  static const int passDurationDays = 30;

  // Phase 2: optional promotions.
  static const int boost7Days = 199;
  static const int boost30Days = 499;
  static const int genreSpotlight = 299;

  // Phase 4: proposed subscriptions.
  static const int musicianPro = 99;
  static const int venuePro = 999;
  static const int recruiter = 799;

  // Phase 5 activation condition.
  static const int laterBookingThreshold = 50;

  // Worked example used on the pricing page.
  static const int exampleGigBudget = 5000;
  static const int examplePhase3Fee = 150;
  static const int examplePhase3Total = 5150;
}

/// The booking fee for a budget at a given percentage.
///
/// Phase 1/2 use 0%, so the fee is zero. Phase 3 uses the configured 3%.
int bookingFee(num budget, {double percent = 0}) {
  final safe = budget.isFinite ? math.max(0, budget) : 0;
  if (percent <= 0) return 0;
  return (safe * percent / 100).round();
}

/// What the venue pays in total: budget + booking fee.
num venueTotal(num budget, {double percent = 0}) {
  final safe = budget.isFinite ? math.max(0, budget) : 0;
  return safe + bookingFee(safe, percent: percent);
}
