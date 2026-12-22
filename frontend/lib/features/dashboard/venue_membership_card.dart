import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';

/// The venue's tier: Free Venue Account or a simulated 30-day pass.
class VenueMembershipCard extends ConsumerStatefulWidget {
  final VenueMembership membership;
  final VoidCallback onRenewed;

  const VenueMembershipCard({
    super.key,
    required this.membership,
    required this.onRenewed,
  });

  @override
  ConsumerState<VenueMembershipCard> createState() =>
      _VenueMembershipCardState();
}

class _VenueMembershipCardState extends ConsumerState<VenueMembershipCard> {
  bool _busy = false;

  Future<void> _renew() async {
    final reference = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: MusikaColors.panel,
        title: const Text('Request Founding Venue Pass'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Send ₱299 via GCash to 0917 000 0000 (Musika Demo), then enter the reference. The pass activates after an admin verifies it.',
              style: TextStyle(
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
    setState(() => _busy = true);
    try {
      await ref.read(dioProvider).post(
        '/membership/request',
        data: {
          'plan_code': 'venue_pass',
          'payment_reference': reference.text.trim(),
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pass payment submitted. Waiting for admin verification.'),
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
      reference.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.membership;
    final active = m.active;
    final expired = m.status == 'expired';
    final expires = m.expiresAt == null
        ? 'Not activated'
        : formatDateShort(m.expiresAt);
    final resets = m.freePostingsResetAt == null
        ? null
        : formatDateShort(m.freePostingsResetAt);
    final rate = m.bookingFeeRate % 1 == 0
        ? m.bookingFeeRate.toStringAsFixed(0)
        : m.bookingFeeRate.toStringAsFixed(1);
    final feeCopy = m.bookingFeeEnabled
        ? '$rate% booking fee on confirmed bookings'
        : 'No booking fee in the current phase';
    final limit = m.monthlyPostingLimit ?? 2;
    final used = m.postingsUsed;

    final title = active ? 'Founding Venue Pass' : 'Free Venue Account';
    final badge = active
        ? 'Active'
        : expired
            ? 'Pass expired'
            : 'Free';
    final detail = active
        ? 'Access until $expires · ${m.daysLeft} days left'
        : '$used of $limit standard gig postings used this month'
            '${resets == null ? '' : ' · resets $resets'}';

    final tierCopy = active
        ? 'Unlimited standard postings · $feeCopy'
        : expired
            ? 'Pass expired on $expires. Renew for unlimited postings. $feeCopy.'
            : '$feeCopy · upgrade for unlimited postings.';

    return Container(
      key: const Key('venueMembershipCard'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MusikaColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active
              ? MusikaColors.accent.withValues(alpha: 0.35)
              : MusikaColors.border,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.storefront_outlined,
                    size: 18,
                    color: MusikaColors.accent,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: MusikaColors.text,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? MusikaColors.accentSoft
                          : MusikaColors.bgSoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: active
                            ? MusikaColors.accent.withValues(alpha: 0.35)
                            : MusikaColors.border,
                      ),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: active
                            ? MusikaColors.accent
                            : MusikaColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                detail,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  height: 1.45,
                  color: MusikaColors.muted,
                ),
              ),
              if (!active) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: limit == 0 ? 0 : (used / limit).clamp(0, 1),
                    minHeight: 5,
                    backgroundColor: MusikaColors.bgSoft,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      used >= limit
                          ? const Color(0xFFFF9296)
                          : MusikaColors.accent,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                tierCopy,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  height: 1.45,
                  color: MusikaColors.muted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                active
                    ? '₱${m.price} / ${m.durationDays} days · manually verified'
                    : 'Free account · pass ₱${m.price} / ${m.durationDays} days · manual verification',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  color: MusikaColors.muted2,
                ),
              ),
            ],
          );
          final button = active
              ? null
              : OutlinedButton(
                  key: const Key('activateVenuePass'),
                  onPressed: _busy ? null : _renew,
                  child: Text(
                    _busy
                        ? 'Submitting…'
                        : (expired
                              ? 'Request pass renewal'
                              : 'Request 30-day pass'),
                  ),
                );
          if (c.maxWidth < 700) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                copy,
                if (button != null) ...[
                  const SizedBox(height: 14),
                  button,
                ],
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: copy),
              if (button != null) ...[
                const SizedBox(width: 20),
                button,
              ],
            ],
          );
        },
      ),
    );
  }
}
