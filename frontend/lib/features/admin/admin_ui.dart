import 'package:flutter/material.dart';

import 'admin_colors.dart';

class AdminPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? action;

  const AdminPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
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
            ),
          ),
          if (action != null) ...[
            SizedBox(width: 16),
            action!,
          ],
        ],
      ),
    );
  }
}

class AdminPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;

  const AdminPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final panel = Container(
      decoration: BoxDecoration(
        color: color ?? AdminColors.panel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AdminColors.border),
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return panel;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: panel,
      ),
    );
  }
}

class AdminSectionTitle extends StatelessWidget {
  final String title;
  final String? trailing;
  final Widget? action;

  const AdminSectionTitle(this.title, {super.key, this.trailing, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          if (trailing != null) ...[
            SizedBox(width: 8),
            Text(
              trailing!,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                color: AdminColors.muted2,
              ),
            ),
          ],
          Spacer(),
          ?action,
        ],
      ),
    );
  }
}

class AdminStat extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final Color? accent;

  const AdminStat({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return AdminPanel(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: accent ?? AdminColors.text,
            ),
          ),
          if (sub != null) ...[
            SizedBox(height: 2),
            Text(
              sub!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                color: AdminColors.muted2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AdminStatusPill extends StatelessWidget {
  final String status;

  const AdminStatusPill(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase();
    late final Color color;
    late final Color bg;
    if (s == 'pending' || s == 'shortlisting' || s == 'viewed') {
      color = AdminColors.amberInk;
      bg = AdminColors.amber;
    } else if (s == 'rejected' || s == 'suspended' || s == 'disputed') {
      color = AdminColors.red;
      bg = AdminColors.red.withValues(alpha: 0.12);
    } else if (s == 'verified' || s == 'paid' || s == 'active' || s == 'accepted') {
      color = AdminColors.accent;
      bg = AdminColors.accentSoft;
    } else {
      color = AdminColors.muted;
      bg = AdminColors.panel;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        status
            .split('_')
            .map((word) => word.isEmpty
                ? word
                : word[0].toUpperCase() + word.substring(1))
            .join(' '),
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: color,
        ),
      ),
    );
  }
}

class AdminEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const AdminEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return AdminPanel(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      child: Column(
        children: [
          Icon(icon, size: 30, color: AdminColors.muted2),
          SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.5,
              color: AdminColors.muted,
            ),
          ),
          if (action != null) ...[SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}

String adminMoney(String raw) {
  final value = double.tryParse(raw) ?? 0;
  final whole = value.round();
  final digits = whole.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '₱$buffer';
}

String adminAgo(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';
}
