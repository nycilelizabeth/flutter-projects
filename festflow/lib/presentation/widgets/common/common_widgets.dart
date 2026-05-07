import 'package:flutter/material.dart';
import 'package:festflow/core/theme/app_theme.dart';

class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? accent;
  final Widget? trailing;

  const StatCard({super.key, required this.label, required this.value, required this.icon, this.accent, this.trailing});

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppColors.primary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: color),
          ),
          if (trailing != null) trailing!,
        ]),
        const SizedBox(height: 14),
        Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.5)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w500)),
      ]),
    );
  }
}

class ScanResultBadge extends StatelessWidget {
  final String status;
  final String message;
  const ScanResultBadge({super.key, required this.status, required this.message});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    switch (status) {
      case 'success': color = AppColors.success; icon = Icons.check_circle_rounded; break;
      case 'already_checked_in': color = AppColors.warning; icon = Icons.info_rounded; break;
      default: color = AppColors.error; icon = Icons.cancel_rounded;
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: color),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color)),
      ]),
    );
  }
}

class AlertBanner extends StatelessWidget {
  final String message;
  final bool isUrgent;
  const AlertBanner({super.key, required this.message, required this.isUrgent});

  @override
  Widget build(BuildContext context) {
    final color = isUrgent ? AppColors.error : AppColors.secondary;
    final bg = isUrgent ? AppColors.errorTint : AppColors.secondaryTint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.25))),
      child: Row(children: [
        Icon(isUrgent ? Icons.warning_rounded : Icons.info_outline_rounded, color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w500))),
      ]),
    );
  }
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      color: AppColors.warningTint,
      child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.wifi_off_rounded, size: 14, color: AppColors.warning),
        SizedBox(width: 6),
        Text('Offline Mode – Scans will sync when connected',
            style: TextStyle(fontSize: 12, color: AppColors.warning, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class RoleBadge extends StatelessWidget {
  final String role;
  const RoleBadge({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    Color color; Color bg;
    switch (role) {
      case 'SUPER_ADMIN': color = AppColors.error; bg = AppColors.errorTint; break;
      case 'ADMIN': color = AppColors.secondary; bg = AppColors.secondaryTint; break;
      default: color = AppColors.success; bg = AppColors.successTint;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(role.replaceAll('_', ' '),
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.3)),
    );
  }
}
