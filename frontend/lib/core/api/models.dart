import 'dart:convert';

class MusikaUser {
  final String id;
  final String role;
  final String name;
  final String email;
  final String location;
  final String? photoUrl;
  final String? createdAt;

  MusikaUser({required this.id, required this.role, required this.name, required this.email, required this.location, this.photoUrl, this.createdAt});

  factory MusikaUser.fromJson(Map<String, dynamic> j) => MusikaUser(
        id: j['id'].toString(),
        role: j['role'].toString(),
        name: j['name'].toString(),
        email: j['email'].toString(),
        location: (j['location'] ?? '').toString(),
        photoUrl: j['photo_url']?.toString(),
        createdAt: j['created_at']?.toString(),
      );
}

class Musician {
  final String id;
  final String name;
  final String email;
  final String location;
  final String? photoUrl;
  final List<String> genres;
  final String bio;
  final double rateMin;
  final bool available;
  final String? demoLink;
  final String primaryRole;
  final String experienceLevel;
  final int yearsExperience;
  final String availabilityStatus;
  final String performanceType;
  final List<String> skills;
  final String qualifications;
  final String province;
  final String region;
  final bool openToOpportunities;
  final double? averageRating;
  final int reviewCount;
  final List<Review> reviews;

  Musician({
    required this.id,
    required this.name,
    required this.email,
    required this.location,
    required this.genres,
    required this.bio,
    required this.rateMin,
    required this.available,
    this.photoUrl,
    this.demoLink,
    this.primaryRole = '',
    this.experienceLevel = '',
    this.yearsExperience = 0,
    this.availabilityStatus = 'available',
    this.performanceType = '',
    this.skills = const [],
    this.qualifications = '',
    this.province = '',
    this.region = '',
    this.openToOpportunities = true,
    this.averageRating,
    this.reviewCount = 0,
    this.reviews = const [],
  });

  double get rate => rateMin;

  factory Musician.fromJson(Map<String, dynamic> j) => Musician(
        id: j['id'].toString(),
        name: j['name'].toString(),
        email: j['email'].toString(),
        location: (j['location'] ?? '').toString(),
        photoUrl: j['photo_url']?.toString(),
        genres: ((j['genres'] as List?) ?? []).map((e) => e.toString()).toList(),
        bio: (j['bio'] ?? '').toString(),
        rateMin: double.tryParse(j['rate_min']?.toString() ?? '0') ?? 0,
        available: (j['available'] ?? false) == true,
        demoLink: j['demo_link']?.toString(),
        primaryRole: (j['primary_role'] ?? '').toString(),
        experienceLevel: (j['experience_level'] ?? '').toString(),
        yearsExperience: int.tryParse(j['years_experience']?.toString() ?? '0') ?? 0,
        availabilityStatus: (j['availability_status'] ?? 'available').toString(),
        performanceType: (j['performance_type'] ?? '').toString(),
        skills: ((j['skills'] as List?) ?? []).map((e) => e.toString()).toList(),
        qualifications: (j['qualifications'] ?? '').toString(),
        province: (j['province'] ?? '').toString(),
        region: (j['region'] ?? '').toString(),
        openToOpportunities: (j['open_to_opportunities'] ?? true) == true,
        averageRating: j['average_rating'] == null ? null : double.tryParse(j['average_rating'].toString()),
        reviewCount: j['review_count'] is int ? j['review_count'] as int : int.tryParse(j['review_count']?.toString() ?? '0') ?? 0,
        reviews: ((j['reviews'] as List?) ?? []).map((e) => Review.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class Gig {
  final String id;
  final String clientId;
  final String? clientName;
  final String? clientPhotoUrl;
  final String title;
  final String genreNeeded;
  final String location;
  final String? date;
  final double budget;

  /// Current Phase 3 percentage from the API (0 while Phase 3 is off).
  final double? bookingFeeRate;

  /// Proposed venue-only fee from the API (clamped ₱100–₱500).
  final double? bookingFee;

  /// Budget + booking fee, as returned by the API.
  final double? venueTotal;

  /// The musician's final compensation; always the agreed budget.
  final double? musicianReceives;

  /// True once a confirmed booking has frozen the fee.
  final bool bookingFeeConfirmed;
  final String description;
  final String status;
  final int applicantCount;

  /// Whether the signed-in user may leave a review for this gig.
  final bool canReview;

  /// Whether the signed-in user has already reviewed this gig.
  final bool hasReviewed;

  final String? createdAt;

  Gig({
    required this.id,
    required this.clientId,
    this.clientName,
    this.clientPhotoUrl,
    required this.title,
    required this.genreNeeded,
    required this.location,
    this.date,
    required this.budget,
    this.bookingFeeRate,
    this.bookingFee,
    this.venueTotal,
    this.musicianReceives,
    this.bookingFeeConfirmed = false,
    required this.description,
    required this.status,
    this.applicantCount = 0,
    this.canReview = false,
    this.hasReviewed = false,
    this.createdAt,
  });

  factory Gig.fromJson(Map<String, dynamic> j) => Gig(
        id: j['id'].toString(),
        clientId: (j['client_id'] ?? '').toString(),
        clientName: j['client_name']?.toString(),
        clientPhotoUrl: j['client_photo_url']?.toString(),
        title: j['title'].toString(),
        genreNeeded: (j['genre_needed'] ?? '').toString(),
        location: (j['location'] ?? '').toString(),
        date: j['date']?.toString(),
        budget: double.tryParse(j['budget']?.toString() ?? '0') ?? 0,
        bookingFeeRate: j['booking_fee_rate'] == null
            ? null
            : double.tryParse(j['booking_fee_rate'].toString()),
        bookingFee: j['booking_fee'] == null ? null : double.tryParse(j['booking_fee'].toString()),
        venueTotal: j['venue_total'] == null ? null : double.tryParse(j['venue_total'].toString()),
        musicianReceives: j['musician_receives'] == null
            ? null
            : double.tryParse(j['musician_receives'].toString()),
        bookingFeeConfirmed: (j['booking_fee_confirmed'] ?? false) == true,
        description: (j['description'] ?? '').toString(),
        status: (j['status'] ?? '').toString(),
        applicantCount: j['applicant_count'] is int ? j['applicant_count'] as int : int.tryParse(j['applicant_count']?.toString() ?? '0') ?? 0,
        canReview: (j['can_review'] ?? false) == true,
        hasReviewed: (j['has_reviewed'] ?? false) == true,
        createdAt: j['created_at']?.toString(),
      );
}

class GigApplication {
  final String id;
  final String gigId;
  final String musicianId;
  final String? musicianName;
  final String? gigTitle;
  final String? gigStatus;
  final String message;
  final String? demoLink;
  final String status;
  final String? createdAt;

  GigApplication({
    required this.id,
    required this.gigId,
    required this.musicianId,
    this.musicianName,
    this.gigTitle,
    this.gigStatus,
    required this.message,
    this.demoLink,
    required this.status,
    this.createdAt,
  });

  factory GigApplication.fromJson(Map<String, dynamic> j) => GigApplication(
        id: j['id'].toString(),
        gigId: (j['gig_id'] ?? '').toString(),
        musicianId: (j['musician_id'] ?? '').toString(),
        musicianName: j['musician_name']?.toString(),
        gigTitle: j['gig_title']?.toString(),
        gigStatus: j['gig_status']?.toString(),
        message: (j['message'] ?? '').toString(),
        demoLink: j['demo_link']?.toString(),
        status: (j['status'] ?? '').toString(),
        createdAt: j['created_at']?.toString(),
      );
}

class Invite {
  final String id;
  final String recruiterId;
  final String? recruiterName;
  final String musicianId;
  final String? musicianName;
  final String message;
  final String status;
  final String? createdAt;

  Invite({
    required this.id,
    required this.recruiterId,
    this.recruiterName,
    required this.musicianId,
    this.musicianName,
    required this.message,
    required this.status,
    this.createdAt,
  });

  factory Invite.fromJson(Map<String, dynamic> j) => Invite(
        id: j['id'].toString(),
        recruiterId: (j['recruiter_id'] ?? '').toString(),
        recruiterName: j['recruiter_name']?.toString(),
        musicianId: (j['musician_id'] ?? '').toString(),
        musicianName: j['musician_name']?.toString(),
        message: (j['message'] ?? '').toString(),
        status: (j['status'] ?? '').toString(),
        createdAt: j['created_at']?.toString(),
      );
}

class Review {
  final String id;
  final String toUserId;
  final String? toUserName;
  final String fromUserId;
  final String? fromUserName;
  final String gigId;
  final int rating;
  final String comment;
  final String? createdAt;

  Review({
    required this.id,
    required this.toUserId,
    this.toUserName,
    required this.fromUserId,
    this.fromUserName,
    required this.gigId,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> j) => Review(
        id: j['id'].toString(),
        toUserId: (j['to_user_id'] ?? '').toString(),
        toUserName: j['to_user_name']?.toString(),
        fromUserId: (j['from_user_id'] ?? '').toString(),
        fromUserName: j['from_user_name']?.toString(),
        gigId: (j['gig_id'] ?? '').toString(),
        rating: j['rating'] is int ? j['rating'] as int : int.tryParse(j['rating']?.toString() ?? '0') ?? 0,
        comment: (j['comment'] ?? '').toString(),
        createdAt: j['created_at']?.toString(),
      );
}

/// The signed-in user's own profile, as the dashboard shows it.
class DashboardProfile {
  final String name;
  final String location;
  final String? photoUrl;
  final String role;
  final List<String> genres;
  final bool available;

  /// How much of the profile is filled in, 0-100.
  final int strength;

  /// The parts that are not filled in, as friendly labels.
  final List<String> missing;

  DashboardProfile({
    required this.name,
    required this.location,
    required this.role,
    this.photoUrl,
    this.genres = const [],
    this.available = true,
    this.strength = 0,
    this.missing = const [],
  });

  factory DashboardProfile.fromJson(Map<String, dynamic> j) => DashboardProfile(
        name: (j['name'] ?? '').toString(),
        location: (j['location'] ?? '').toString(),
        photoUrl: j['photo_url']?.toString(),
        role: (j['role'] ?? '').toString(),
        genres: ((j['genres'] as List?) ?? []).map((e) => e.toString()).toList(),
        available: (j['available'] ?? true) == true,
        strength: int.tryParse(j['strength']?.toString() ?? '0') ?? 0,
        missing: ((j['missing'] as List?) ?? []).map((e) => e.toString()).toList(),
      );

  /// "Add a photo and a bio so venues recognise you."
  String hint(String audience) {
    if (missing.isEmpty) return 'Your profile is looking sharp.';
    final list = missing.length == 1
        ? missing.first
        : '${missing.sublist(0, missing.length - 1).join(', ')} and ${missing.last}';
    return 'Add $list so $audience recognise you.';
  }
}

class Dashboard {
  final String role;
  final Map<String, dynamic> raw;
  final List<dynamic> recentActivity;

  Dashboard({required this.role, required this.raw, this.recentActivity = const []});

  factory Dashboard.fromJson(Map<String, dynamic> j) => Dashboard(
        role: (j['role'] ?? '').toString(),
        raw: j,
        recentActivity: ((j['recent_activity'] as List?) ?? []).toList(),
      );

  int? get(String key) => raw[key] is int ? raw[key] as int : int.tryParse(raw[key]?.toString() ?? '');
  double? getD(String key) => raw[key] == null ? null : double.tryParse(raw[key].toString());

  DashboardProfile? get profile {
    final p = raw['profile'];
    if (p is Map<String, dynamic>) return DashboardProfile.fromJson(p);
    return null;
  }

  /// Simulated 30-day Founding Venue Pass, for client accounts.
  VenueMembership? get venueMembership {
    final m = raw['venue_membership'];
    if (m is Map<String, dynamic>) return VenueMembership.fromJson(m);
    return null;
  }

  /// How many things are waiting for this user to answer.
  int get replyNeededCount => get('reply_needed_count') ?? 0;

  /// Who is waiting on the user.
  String? get replyNeededFrom => raw['reply_needed_from']?.toString();

  /// What the wait is about (the gig title, for an application).
  String? get replyNeededContext => raw['reply_needed_context']?.toString();
}

class VenueMembership {
  /// "none", "active" or "expired".
  final String status;

  /// "free" or "founding_pass".
  final String plan;
  final bool active;
  final String? startedAt;
  final String? expiresAt;
  final int daysLeft;
  final int renewalCount;
  final int price;
  final int durationDays;
  final int postingsUsed;
  final int? monthlyPostingLimit;
  final int? postingsRemaining;
  final bool unlimitedPostings;
  final String? freePostingsResetAt;
  final bool bookingFeeEnabled;
  final double bookingFeeRate;
  final bool simulated;

  VenueMembership({
    required this.status,
    this.plan = 'free',
    required this.active,
    this.startedAt,
    this.expiresAt,
    this.daysLeft = 0,
    this.renewalCount = 0,
    this.price = 299,
    this.durationDays = 30,
    this.postingsUsed = 0,
    this.monthlyPostingLimit,
    this.postingsRemaining,
    this.unlimitedPostings = false,
    this.freePostingsResetAt,
    this.bookingFeeEnabled = false,
    this.bookingFeeRate = 0,
    this.simulated = true,
  });

  bool get isPass => active && plan == 'founding_pass';

  factory VenueMembership.fromJson(Map<String, dynamic> j) {
    int? nullableInt(dynamic value) {
      if (value == null) return null;
      if (value is int) return value;
      return int.tryParse(value.toString());
    }

    return VenueMembership(
      status: (j['status'] ?? 'none').toString(),
      plan: (j['plan'] ?? 'free').toString(),
      active: (j['active'] ?? false) == true,
      startedAt: j['started_at']?.toString(),
      expiresAt: j['expires_at']?.toString(),
      daysLeft: nullableInt(j['days_left']) ?? 0,
      renewalCount: nullableInt(j['renewal_count']) ?? 0,
      price: nullableInt(j['price']) ?? 299,
      durationDays: nullableInt(j['duration_days']) ?? 30,
      postingsUsed: nullableInt(j['postings_used']) ?? 0,
      monthlyPostingLimit: nullableInt(j['monthly_posting_limit']),
      postingsRemaining: nullableInt(j['postings_remaining']),
      unlimitedPostings: (j['unlimited_postings'] ?? false) == true,
      freePostingsResetAt: j['free_postings_reset_at']?.toString(),
      bookingFeeEnabled: (j['booking_fee_enabled'] ?? false) == true,
      bookingFeeRate: double.tryParse(
            j['booking_fee_rate']?.toString() ?? '',
          ) ??
          0,
      simulated: (j['simulated'] ?? true) == true,
    );
  }
}

class MonetizationPhase {
  final int phase;
  final String key;
  final String name;
  final String timeline;
  final String summary;
  final String status;
  final bool active;
  final bool implemented;
  final bool toggleable;
  final String? activationCondition;

  MonetizationPhase({
    required this.phase,
    required this.key,
    required this.name,
    required this.timeline,
    required this.summary,
    required this.status,
    required this.active,
    required this.implemented,
    this.toggleable = false,
    this.activationCondition,
  });

  factory MonetizationPhase.fromJson(Map<String, dynamic> j) => MonetizationPhase(
        phase: int.tryParse(j['phase']?.toString() ?? '0') ?? 0,
        key: (j['key'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        timeline: (j['timeline'] ?? '').toString(),
        summary: (j['summary'] ?? '').toString(),
        status: (j['status'] ?? 'locked').toString(),
        active: (j['active'] ?? false) == true,
        implemented: (j['implemented'] ?? false) == true,
        toggleable: (j['toggleable'] ?? false) == true,
        activationCondition: j['activation_condition']?.toString(),
      );
}

class BookingFeeConfig {
  final bool enabled;
  final int phase;
  final double percent;
  final String payer;
  final String appliesTo;

  BookingFeeConfig({
    required this.enabled,
    this.phase = 3,
    this.percent = 3,
    this.payer = 'venue',
    this.appliesTo = 'successfully confirmed bookings',
  });

  factory BookingFeeConfig.fromJson(Map<String, dynamic> j) => BookingFeeConfig(
        enabled: (j['enabled'] ?? false) == true,
        phase: int.tryParse(j['phase']?.toString() ?? '3') ?? 3,
        percent: double.tryParse(j['percent']?.toString() ?? '3') ?? 3,
        payer: (j['payer'] ?? 'venue').toString(),
        appliesTo: (j['applies_to'] ?? 'successfully confirmed bookings').toString(),
      );
}

class PromotionItem {
  final String key;
  final String name;
  final double price;
  final int durationDays;
  final String benefits;

  PromotionItem({
    required this.key,
    required this.name,
    required this.price,
    required this.durationDays,
    required this.benefits,
  });

  factory PromotionItem.fromJson(Map<String, dynamic> j) => PromotionItem(
        key: (j['key'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        price: double.tryParse(j['price']?.toString() ?? '0') ?? 0,
        durationDays: int.tryParse(j['duration_days']?.toString() ?? '0') ?? 0,
        benefits: (j['benefits'] ?? '').toString(),
      );
}

class PromotionsConfig {
  final bool enabled;
  final int phase;
  final bool active;
  final List<PromotionItem> items;

  PromotionsConfig({
    required this.enabled,
    this.phase = 2,
    this.active = false,
    this.items = const [],
  });

  factory PromotionsConfig.fromJson(Map<String, dynamic> j) => PromotionsConfig(
        enabled: (j['enabled'] ?? false) == true,
        phase: int.tryParse(j['phase']?.toString() ?? '2') ?? 2,
        active: (j['active'] ?? false) == true,
        items: ((j['items'] as List?) ?? [])
            .map((e) => PromotionItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class SubscriptionPlan {
  final String key;
  final String name;
  final double price;
  final String billingPeriod;
  final String renewalTerms;
  final List<String> features;

  SubscriptionPlan({
    required this.key,
    required this.name,
    required this.price,
    required this.billingPeriod,
    required this.renewalTerms,
    this.features = const [],
  });

  factory SubscriptionPlan.fromJson(Map<String, dynamic> j) => SubscriptionPlan(
        key: (j['key'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        price: double.tryParse(j['price']?.toString() ?? '0') ?? 0,
        billingPeriod: (j['billing_period'] ?? 'monthly').toString(),
        renewalTerms: (j['renewal_terms'] ?? '').toString(),
        features: ((j['features'] as List?) ?? []).map((e) => e.toString()).toList(),
      );
}

class SubscriptionsConfig {
  final bool enabled;
  final int phase;
  final bool plansDefined;
  final List<SubscriptionPlan> plans;

  SubscriptionsConfig({
    required this.enabled,
    this.phase = 4,
    this.plansDefined = true,
    this.plans = const [],
  });

  factory SubscriptionsConfig.fromJson(Map<String, dynamic> j) => SubscriptionsConfig(
        enabled: (j['enabled'] ?? false) == true,
        phase: int.tryParse(j['phase']?.toString() ?? '4') ?? 4,
        plansDefined: (j['plans_defined'] ?? true) == true,
        plans: ((j['plans'] as List?) ?? [])
            .map((e) => SubscriptionPlan.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class PaymentsConfig {
  final bool enabled;
  final int phase;
  final bool integrationReady;
  final int monthlyBookingTarget;
  final int monthlySuccessfulBookings;
  final String commissionStructure;

  PaymentsConfig({
    required this.enabled,
    this.phase = 5,
    this.integrationReady = false,
    this.monthlyBookingTarget = 50,
    this.monthlySuccessfulBookings = 0,
    this.commissionStructure = 'To be defined before activation.',
  });

  factory PaymentsConfig.fromJson(Map<String, dynamic> j) => PaymentsConfig(
        enabled: (j['enabled'] ?? false) == true,
        phase: int.tryParse(j['phase']?.toString() ?? '5') ?? 5,
        integrationReady: (j['payment_integration_ready'] ?? false) == true,
        monthlyBookingTarget:
            int.tryParse(j['monthly_booking_target']?.toString() ?? '50') ?? 50,
        monthlySuccessfulBookings:
            int.tryParse(j['monthly_successful_bookings']?.toString() ?? '0') ?? 0,
        commissionStructure:
            (j['commission_structure'] ?? 'To be defined before activation.').toString(),
      );
}

class RecruitmentFeeTransaction {
  final String id;
  final String payer;
  final double amount;
  final String status;
  final String provider;
  final String? providerReference;
  final String? paidAt;
  final String? createdAt;

  RecruitmentFeeTransaction({
    required this.id,
    required this.payer,
    required this.amount,
    required this.status,
    required this.provider,
    this.providerReference,
    this.paidAt,
    this.createdAt,
  });

  factory RecruitmentFeeTransaction.fromJson(Map<String, dynamic> j) =>
      RecruitmentFeeTransaction(
        id: (j['id'] ?? '').toString(),
        payer: (j['payer'] ?? '').toString(),
        amount: double.tryParse(j['amount']?.toString() ?? '0') ?? 0,
        status: (j['status'] ?? '').toString(),
        provider: (j['provider'] ?? '').toString(),
        providerReference: j['provider_reference']?.toString(),
        paidAt: j['paid_at']?.toString(),
        createdAt: j['created_at']?.toString(),
      );
}

class RecruitmentAudit {
  final String id;
  final String action;
  final String? fromStatus;
  final String? toStatus;
  final String note;
  final String? actorName;
  final String? createdAt;

  RecruitmentAudit({
    required this.id,
    required this.action,
    this.fromStatus,
    this.toStatus,
    required this.note,
    this.actorName,
    this.createdAt,
  });

  factory RecruitmentAudit.fromJson(Map<String, dynamic> j) => RecruitmentAudit(
        id: (j['id'] ?? '').toString(),
        action: (j['action'] ?? '').toString(),
        fromStatus: j['from_status']?.toString(),
        toStatus: j['to_status']?.toString(),
        note: (j['note'] ?? '').toString(),
        actorName: j['actor_name']?.toString(),
        createdAt: j['created_at']?.toString(),
      );
}

class RecruitmentPlacement {
  final String id;
  final String recruiterId;
  final String? recruiterName;
  final String musicianId;
  final String? musicianName;
  final String clientId;
  final String? clientName;
  final String? inviteId;
  final String projectName;
  final String description;
  final String roleNeeded;
  final String location;
  final String? performanceDate;
  final double? compensation;
  final String requirements;
  final String message;
  final double feeAmount;
  final String feePayer;
  final String status;
  final String paymentStatus;
  final String? musicianAcceptedAt;
  final String? clientConfirmedAt;
  final String? successfulAt;
  final String? verifiedAt;
  final String disputeNote;
  final String? createdAt;
  final RecruitmentFeeTransaction? feeTransaction;
  final List<RecruitmentAudit> audits;

  RecruitmentPlacement({
    required this.id,
    required this.recruiterId,
    this.recruiterName,
    required this.musicianId,
    this.musicianName,
    required this.clientId,
    this.clientName,
    this.inviteId,
    required this.projectName,
    required this.description,
    required this.roleNeeded,
    required this.location,
    this.performanceDate,
    this.compensation,
    required this.requirements,
    required this.message,
    required this.feeAmount,
    required this.feePayer,
    required this.status,
    required this.paymentStatus,
    this.musicianAcceptedAt,
    this.clientConfirmedAt,
    this.successfulAt,
    this.verifiedAt,
    this.disputeNote = '',
    this.createdAt,
    this.feeTransaction,
    this.audits = const [],
  });

  factory RecruitmentPlacement.fromJson(Map<String, dynamic> j) =>
      RecruitmentPlacement(
        id: (j['id'] ?? '').toString(),
        recruiterId: (j['recruiter_id'] ?? '').toString(),
        recruiterName: j['recruiter_name']?.toString(),
        musicianId: (j['musician_id'] ?? '').toString(),
        musicianName: j['musician_name']?.toString(),
        clientId: (j['client_id'] ?? '').toString(),
        clientName: j['client_name']?.toString(),
        inviteId: j['invite_id']?.toString(),
        projectName: (j['project_name'] ?? '').toString(),
        description: (j['description'] ?? '').toString(),
        roleNeeded: (j['role_needed'] ?? '').toString(),
        location: (j['location'] ?? '').toString(),
        performanceDate: j['performance_date']?.toString(),
        compensation: j['compensation'] == null
            ? null
            : double.tryParse(j['compensation'].toString()),
        requirements: (j['requirements'] ?? '').toString(),
        message: (j['message'] ?? '').toString(),
        feeAmount: double.tryParse(j['fee_amount']?.toString() ?? '175') ?? 175,
        feePayer: (j['fee_payer'] ?? 'recruiter').toString(),
        status: (j['status'] ?? '').toString(),
        paymentStatus: (j['payment_status'] ?? 'pending').toString(),
        musicianAcceptedAt: j['musician_accepted_at']?.toString(),
        clientConfirmedAt: j['client_confirmed_at']?.toString(),
        successfulAt: j['successful_at']?.toString(),
        verifiedAt: j['verified_at']?.toString(),
        disputeNote: (j['dispute_note'] ?? '').toString(),
        createdAt: j['created_at']?.toString(),
        feeTransaction: j['fee_transaction'] is Map<String, dynamic>
            ? RecruitmentFeeTransaction.fromJson(
                j['fee_transaction'] as Map<String, dynamic>,
              )
            : null,
        audits: ((j['audits'] as List?) ?? [])
            .map((e) => RecruitmentAudit.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class RecruitmentSummary {
  final int totalRequests;
  final int musiciansDiscovered;
  final int shortlistedMusicians;
  final int successfulPlacements;
  final int pendingPlacements;
  final double totalFees;
  final double pendingFees;
  final double paidFees;

  RecruitmentSummary({
    required this.totalRequests,
    required this.musiciansDiscovered,
    required this.shortlistedMusicians,
    required this.successfulPlacements,
    required this.pendingPlacements,
    required this.totalFees,
    required this.pendingFees,
    required this.paidFees,
  });

  factory RecruitmentSummary.fromJson(Map<String, dynamic> j) =>
      RecruitmentSummary(
        totalRequests: int.tryParse(j['total_requests']?.toString() ?? '0') ?? 0,
        musiciansDiscovered:
            int.tryParse(j['musicians_discovered']?.toString() ?? '0') ?? 0,
        shortlistedMusicians:
            int.tryParse(j['shortlisted_musicians']?.toString() ?? '0') ?? 0,
        successfulPlacements:
            int.tryParse(j['successful_placements']?.toString() ?? '0') ?? 0,
        pendingPlacements:
            int.tryParse(j['pending_placements']?.toString() ?? '0') ?? 0,
        totalFees: double.tryParse(j['total_fees']?.toString() ?? '0') ?? 0,
        pendingFees: double.tryParse(j['pending_fees']?.toString() ?? '0') ?? 0,
        paidFees: double.tryParse(j['paid_fees']?.toString() ?? '0') ?? 0,
      );
}

class RecruitmentClient {
  final String id;
  final String name;
  final String location;

  RecruitmentClient({
    required this.id,
    required this.name,
    required this.location,
  });

  factory RecruitmentClient.fromJson(Map<String, dynamic> j) => RecruitmentClient(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        location: (j['location'] ?? '').toString(),
      );
}

class MonetizationStatus {
  final int currentPhase;
  final List<MonetizationPhase> phases;
  final BookingFeeConfig bookingFee;
  final PromotionsConfig promotions;
  final SubscriptionsConfig subscriptions;
  final PaymentsConfig payments;

  MonetizationStatus({
    required this.currentPhase,
    required this.phases,
    required this.bookingFee,
    required this.promotions,
    required this.subscriptions,
    required this.payments,
  });

  bool get bookingFeesActive => bookingFee.enabled;

  static Map<String, dynamic> defaultJson() => {
        'current_phase': 1,
        'phases': [
          {
            'phase': 1,
            'key': 'initial_growth',
            'name': 'Initial growth',
            'timeline': 'Months 1–2',
            'summary': 'Free access for musicians and venues, with the optional Founding Venue Pass.',
            'status': 'active',
            'active': true,
            'implemented': true,
            'toggleable': false,
            'activation_condition': 'Always active.',
          },
          {
            'phase': 2,
            'key': 'promotions',
            'name': 'Optional promotional revenue',
            'timeline': 'Months 3–5',
            'summary': 'Paid Gig Boosts and Genre Spotlights.',
            'status': 'planned',
            'active': false,
            'implemented': false,
            'toggleable': false,
            'activation_condition': 'Promotion checkout and a verified payment flow must be implemented.',
          },
          {
            'phase': 3,
            'key': 'booking_fees',
            'name': 'Venue booking fees',
            'timeline': 'Month 6 onward',
            'summary': 'A 3% venue-only fee on successfully confirmed bookings.',
            'status': 'available',
            'active': false,
            'implemented': true,
            'toggleable': true,
            'activation_condition': 'Administrator activation; the rate is configurable.',
          },
          {
            'phase': 4,
            'key': 'subscriptions',
            'name': 'Subscription expansion',
            'timeline': 'After repeat usage',
            'summary': 'Musician Pro, Venue Pro and a Recruiter subscription.',
            'status': 'planned',
            'active': false,
            'implemented': false,
            'toggleable': false,
            'activation_condition': 'Plans defined and subscription billing implemented.',
          },
          {
            'phase': 5,
            'key': 'payments',
            'name': 'Integrated payments and commissions',
            'timeline': '50+ successful bookings per month',
            'summary': 'Payment processing, payouts, refunds and transaction records.',
            'status': 'locked',
            'active': false,
            'implemented': false,
            'toggleable': false,
            'activation_condition': '50+ monthly successful bookings and a secure payment integration.',
          },
        ],
        'booking_fee': {
          'enabled': false,
          'phase': 3,
          'percent': '3.00',
          'payer': 'venue',
          'applies_to': 'successfully confirmed bookings',
        },
        'promotions': {
          'enabled': false,
          'phase': 2,
          'active': false,
          'items': [
            {'key': 'boost_7d', 'name': '7-Day Gig Boost', 'price': '199', 'duration_days': 7, 'benefits': 'Pinned placement on the gig board for one week.'},
            {'key': 'boost_30d', 'name': '30-Day Gig Boost', 'price': '499', 'duration_days': 30, 'benefits': 'Pinned placement for a month, plus a genre highlight.'},
            {'key': 'genre_spotlight', 'name': 'Genre Spotlight', 'price': '299', 'duration_days': 30, 'benefits': 'Featured placement in the chosen genre row.'},
          ],
        },
        'subscriptions': {
          'enabled': false,
          'phase': 4,
          'plans_defined': true,
          'plans': [
            {
              'key': 'musician_pro',
              'name': 'Musician Pro',
              'price': '99',
              'billing_period': 'monthly',
              'renewal_terms': 'Renews every month until cancelled.',
              'features': ['Highlighted profile', 'Directory priority', 'Extra demo slots'],
            },
            {
              'key': 'venue_pro',
              'name': 'Venue Pro',
              'price': '999',
              'billing_period': 'monthly',
              'renewal_terms': 'Renews every month until cancelled.',
              'features': ['Advanced applicant tools', 'Repeat-hiring dashboard', 'Priority support'],
            },
            {
              'key': 'recruiter',
              'name': 'Recruiter Subscription',
              'price': '799',
              'billing_period': 'monthly',
              'renewal_terms': 'Renews every month until cancelled.',
              'features': ['Musician discovery filters', 'More invitations', 'Talent-pool tools'],
            },
          ],
        },
        'payments': {
          'enabled': false,
          'phase': 5,
          'payment_integration_ready': false,
          'monthly_booking_target': 50,
          'monthly_successful_bookings': 0,
          'commission_structure': 'To be defined before activation.',
        },
      };

  factory MonetizationStatus.defaults() =>
      MonetizationStatus.fromJson(defaultJson());

  factory MonetizationStatus.fromJson(Map<String, dynamic> j) {
    final rawPhases = (j['phases'] as List?) ?? [];
    return MonetizationStatus(
      currentPhase: int.tryParse(j['current_phase']?.toString() ?? '1') ?? 1,
      phases: rawPhases
          .map((e) => MonetizationPhase.fromJson(e as Map<String, dynamic>))
          .toList(),
      bookingFee: BookingFeeConfig.fromJson(
        (j['booking_fee'] as Map<String, dynamic>?) ?? {},
      ),
      promotions: PromotionsConfig.fromJson(
        (j['promotions'] as Map<String, dynamic>?) ?? {},
      ),
      subscriptions: SubscriptionsConfig.fromJson(
        (j['subscriptions'] as Map<String, dynamic>?) ?? {},
      ),
      payments: PaymentsConfig.fromJson(
        (j['payments'] as Map<String, dynamic>?) ?? {},
      ),
    );
  }
}

class MonetizationStats {
  final int registeredMusicians;
  final int registeredVenues;
  final int activeVenues;
  final int monthlySuccessfulBookings;
  final double promotionRevenue;
  final double bookingFeeRevenue;
  final double subscriptionRevenue;
  final double commissionRevenue;
  final double recruitmentFeeRevenue;
  final double recruitmentFeePending;
  final int monthlyBookingTarget;
  final bool paymentIntegrationReady;
  final bool phase5Ready;

  MonetizationStats({
    required this.registeredMusicians,
    required this.registeredVenues,
    required this.activeVenues,
    required this.monthlySuccessfulBookings,
    this.promotionRevenue = 0,
    this.bookingFeeRevenue = 0,
    this.subscriptionRevenue = 0,
    this.commissionRevenue = 0,
    this.recruitmentFeeRevenue = 0,
    this.recruitmentFeePending = 0,
    this.monthlyBookingTarget = 50,
    this.paymentIntegrationReady = false,
    this.phase5Ready = false,
  });

  factory MonetizationStats.fromJson(Map<String, dynamic> j) => MonetizationStats(
        registeredMusicians:
            int.tryParse(j['registered_musicians']?.toString() ?? '0') ?? 0,
        registeredVenues:
            int.tryParse(j['registered_venues']?.toString() ?? '0') ?? 0,
        activeVenues: int.tryParse(j['active_venues']?.toString() ?? '0') ?? 0,
        monthlySuccessfulBookings:
            int.tryParse(j['monthly_successful_bookings']?.toString() ?? '0') ?? 0,
        promotionRevenue:
            double.tryParse(j['promotion_revenue']?.toString() ?? '0') ?? 0,
        bookingFeeRevenue:
            double.tryParse(j['booking_fee_revenue']?.toString() ?? '0') ?? 0,
        subscriptionRevenue:
            double.tryParse(j['subscription_revenue']?.toString() ?? '0') ?? 0,
        commissionRevenue:
            double.tryParse(j['commission_revenue']?.toString() ?? '0') ?? 0,
        recruitmentFeeRevenue:
            double.tryParse(j['recruitment_fee_revenue']?.toString() ?? '0') ?? 0,
        recruitmentFeePending:
            double.tryParse(j['recruitment_fee_pending']?.toString() ?? '0') ?? 0,
        monthlyBookingTarget:
            int.tryParse(j['monthly_booking_target']?.toString() ?? '50') ?? 50,
        paymentIntegrationReady: (j['payment_integration_ready'] ?? false) == true,
        phase5Ready: (j['phase_5_ready'] ?? false) == true,
      );
}

class AdminMonetization {
  final MonetizationStatus status;
  final MonetizationStats stats;

  AdminMonetization({required this.status, required this.stats});

  factory AdminMonetization.fromJson(Map<String, dynamic> j) => AdminMonetization(
        status: MonetizationStatus.fromJson(
          (j['status'] as Map<String, dynamic>?) ?? {},
        ),
        stats: MonetizationStats.fromJson(
          (j['stats'] as Map<String, dynamic>?) ?? {},
        ),
      );
}

class BulkSearchPackage {
  final String code;
  final String name;
  final String description;
  final double price;
  final int shortlistLimit;
  final List<String> features;
  final bool active;

  BulkSearchPackage({
    required this.code,
    required this.name,
    required this.description,
    required this.price,
    required this.shortlistLimit,
    this.features = const [],
    this.active = true,
  });

  factory BulkSearchPackage.fromJson(Map<String, dynamic> j) => BulkSearchPackage(
        code: (j['code'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        description: (j['description'] ?? '').toString(),
        price: double.tryParse(j['price']?.toString() ?? '0') ?? 0,
        shortlistLimit: int.tryParse(j['shortlist_limit']?.toString() ?? '0') ?? 0,
        features: ((j['features'] as List?) ?? []).map((e) => e.toString()).toList(),
        active: (j['active'] ?? true) == true,
      );
}

class BulkSearchTransaction {
  final String id;
  final String provider;
  final String paymentReference;
  final String? providerReference;
  final double amount;
  final String currency;
  final String status;
  final String? verifiedAt;
  final String createdAt;

  BulkSearchTransaction({
    required this.id,
    required this.provider,
    required this.paymentReference,
    this.providerReference,
    required this.amount,
    required this.currency,
    required this.status,
    this.verifiedAt,
    required this.createdAt,
  });

  factory BulkSearchTransaction.fromJson(Map<String, dynamic> j) => BulkSearchTransaction(
        id: (j['id'] ?? '').toString(),
        provider: (j['provider'] ?? 'manual').toString(),
        paymentReference: (j['payment_reference'] ?? '').toString(),
        providerReference: j['provider_reference']?.toString(),
        amount: double.tryParse(j['amount']?.toString() ?? '0') ?? 0,
        currency: (j['currency'] ?? 'PHP').toString(),
        status: (j['status'] ?? 'pending').toString(),
        verifiedAt: j['verified_at']?.toString(),
        createdAt: (j['created_at'] ?? '').toString(),
      );
}

class BulkSearchPurchase {
  final String id;
  final String packageCode;
  final String packageName;
  final double price;
  final int shortlistLimit;
  final String status;
  final String createdAt;
  final String? activatedAt;
  final String? sessionId;
  final BulkSearchTransaction? transaction;

  BulkSearchPurchase({
    required this.id,
    required this.packageCode,
    required this.packageName,
    required this.price,
    required this.shortlistLimit,
    required this.status,
    required this.createdAt,
    this.activatedAt,
    this.sessionId,
    this.transaction,
  });

  bool get isPaid => status == 'paid';
  bool get canStart => isPaid && sessionId == null;

  factory BulkSearchPurchase.fromJson(Map<String, dynamic> j) => BulkSearchPurchase(
        id: (j['id'] ?? '').toString(),
        packageCode: (j['package_code'] ?? '').toString(),
        packageName: (j['package_name'] ?? '').toString(),
        price: double.tryParse(j['price']?.toString() ?? '0') ?? 0,
        shortlistLimit: int.tryParse(j['shortlist_limit']?.toString() ?? '0') ?? 0,
        status: (j['status'] ?? 'pending_payment').toString(),
        createdAt: (j['created_at'] ?? '').toString(),
        activatedAt: j['activated_at']?.toString(),
        sessionId: j['session_id']?.toString(),
        transaction: j['transaction'] is Map<String, dynamic>
            ? BulkSearchTransaction.fromJson(j['transaction'] as Map<String, dynamic>)
            : null,
      );
}

class BulkSearchSessionSummary {
  final String id;
  final String title;
  final String packageCode;
  final String packageName;
  final int shortlistLimit;
  final int shortlistCount;
  final int invitationPending;
  final int invitationAccepted;
  final String status;
  final String createdAt;

  BulkSearchSessionSummary({
    required this.id,
    required this.title,
    required this.packageCode,
    required this.packageName,
    required this.shortlistLimit,
    required this.shortlistCount,
    this.invitationPending = 0,
    this.invitationAccepted = 0,
    required this.status,
    required this.createdAt,
  });

  factory BulkSearchSessionSummary.fromJson(Map<String, dynamic> j) =>
      BulkSearchSessionSummary(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? 'Bulk search').toString(),
        packageCode: (j['package_code'] ?? '').toString(),
        packageName: (j['package_name'] ?? '').toString(),
        shortlistLimit: int.tryParse(j['shortlist_limit']?.toString() ?? '0') ?? 0,
        shortlistCount: int.tryParse(j['shortlist_count']?.toString() ?? '0') ?? 0,
        invitationPending:
            int.tryParse(j['invitation_pending']?.toString() ?? '0') ?? 0,
        invitationAccepted:
            int.tryParse(j['invitation_accepted']?.toString() ?? '0') ?? 0,
        status: (j['status'] ?? 'active').toString(),
        createdAt: (j['created_at'] ?? '').toString(),
      );
}

class BulkSearchOverview {
  final List<BulkSearchPackage> packages;
  final List<BulkSearchPurchase> purchases;
  final List<BulkSearchSessionSummary> sessions;
  final int availableCredits;

  BulkSearchOverview({
    required this.packages,
    required this.purchases,
    required this.sessions,
    required this.availableCredits,
  });

  factory BulkSearchOverview.fromJson(Map<String, dynamic> j) => BulkSearchOverview(
        packages: ((j['packages'] as List?) ?? [])
            .map((e) => BulkSearchPackage.fromJson(e as Map<String, dynamic>))
            .toList(),
        purchases: ((j['purchases'] as List?) ?? [])
            .map((e) => BulkSearchPurchase.fromJson(e as Map<String, dynamic>))
            .toList(),
        sessions: ((j['sessions'] as List?) ?? [])
            .map((e) => BulkSearchSessionSummary.fromJson(e as Map<String, dynamic>))
            .toList(),
        availableCredits:
            int.tryParse(j['available_credits']?.toString() ?? '0') ?? 0,
      );
}

class BulkSearchInvitation {
  final String id;
  final String musicianId;
  final String? musicianName;
  final String projectName;
  final String roleNeeded;
  final String status;
  final String? inviteId;
  final String expiresAt;
  final String createdAt;

  BulkSearchInvitation({
    required this.id,
    required this.musicianId,
    this.musicianName,
    required this.projectName,
    required this.roleNeeded,
    required this.status,
    this.inviteId,
    required this.expiresAt,
    required this.createdAt,
  });

  factory BulkSearchInvitation.fromJson(Map<String, dynamic> j) => BulkSearchInvitation(
        id: (j['id'] ?? '').toString(),
        musicianId: (j['musician_id'] ?? '').toString(),
        musicianName: j['musician_name']?.toString(),
        projectName: (j['project_name'] ?? '').toString(),
        roleNeeded: (j['role_needed'] ?? '').toString(),
        status: (j['status'] ?? 'pending').toString(),
        inviteId: j['invite_id']?.toString(),
        expiresAt: (j['expires_at'] ?? '').toString(),
        createdAt: (j['created_at'] ?? '').toString(),
      );
}

class BulkSearchInvitationResult {
  final int sent;
  final List<String> skipped;
  final List<BulkSearchInvitation> invitations;

  BulkSearchInvitationResult({
    required this.sent,
    this.skipped = const [],
    this.invitations = const [],
  });

  factory BulkSearchInvitationResult.fromJson(Map<String, dynamic> j) =>
      BulkSearchInvitationResult(
        sent: int.tryParse(j['sent']?.toString() ?? '0') ?? 0,
        skipped: ((j['skipped'] as List?) ?? []).map((e) => e.toString()).toList(),
        invitations: ((j['invitations'] as List?) ?? [])
            .map((e) => BulkSearchInvitation.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class BulkSearchExport {
  final String filename;
  final String content;

  BulkSearchExport({required this.filename, required this.content});

  factory BulkSearchExport.fromJson(Map<String, dynamic> j) => BulkSearchExport(
        filename: (j['filename'] ?? 'shortlist.csv').toString(),
        content: (j['content'] ?? '').toString(),
      );
}

class AdminBulkPurchase {
  final String id;
  final String recruiterId;
  final String recruiterName;
  final String recruiterEmail;
  final String packageCode;
  final String packageName;
  final double price;
  final int shortlistLimit;
  final String status;
  final String createdAt;
  final String? activatedAt;
  final BulkSearchTransaction? transaction;

  AdminBulkPurchase({
    required this.id,
    required this.recruiterId,
    required this.recruiterName,
    required this.recruiterEmail,
    required this.packageCode,
    required this.packageName,
    required this.price,
    required this.shortlistLimit,
    required this.status,
    required this.createdAt,
    this.activatedAt,
    this.transaction,
  });

  factory AdminBulkPurchase.fromJson(Map<String, dynamic> j) => AdminBulkPurchase(
        id: (j['id'] ?? '').toString(),
        recruiterId: (j['recruiter_id'] ?? '').toString(),
        recruiterName: (j['recruiter_name'] ?? '').toString(),
        recruiterEmail: (j['recruiter_email'] ?? '').toString(),
        packageCode: (j['package_code'] ?? '').toString(),
        packageName: (j['package_name'] ?? '').toString(),
        price: double.tryParse(j['price']?.toString() ?? '0') ?? 0,
        shortlistLimit: int.tryParse(j['shortlist_limit']?.toString() ?? '0') ?? 0,
        status: (j['status'] ?? 'pending_payment').toString(),
        createdAt: (j['created_at'] ?? '').toString(),
        activatedAt: j['activated_at']?.toString(),
        transaction: j['transaction'] is Map<String, dynamic>
            ? BulkSearchTransaction.fromJson(j['transaction'] as Map<String, dynamic>)
            : null,
      );
}

class MusikaPage<T> {
  final List<T> items;
  final int total;
  final int limit;
  final int offset;
  MusikaPage({required this.items, required this.total, required this.limit, required this.offset});
}

MusikaPage<T> pageFrom<T>(Map<String, dynamic> j, T Function(Map<String, dynamic>) parse) {
  final list = ((j['items'] as List?) ?? []).map((e) => parse(e as Map<String, dynamic>)).toList();
  return MusikaPage<T>(
    items: list,
    total: j['total'] is int ? j['total'] as int : int.tryParse(j['total']?.toString() ?? '0') ?? 0,
    limit: j['limit'] is int ? j['limit'] as int : int.tryParse(j['limit']?.toString() ?? '20') ?? 20,
    offset: j['offset'] is int ? j['offset'] as int : int.tryParse(j['offset']?.toString() ?? '0') ?? 0,
  );
}

String prettyJson(Map<String, dynamic> j) => const JsonEncoder.withIndent('  ').convert(j);
