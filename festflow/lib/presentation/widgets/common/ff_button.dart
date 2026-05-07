import 'package:flutter/material.dart';
import 'package:festflow/core/theme/app_theme.dart';

class FFButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool fullWidth;
  final IconData? icon;
  final Color? color;
  final Color? textColor;
  final bool outlined;

  const FFButton({super.key, required this.label, this.onPressed, this.loading = false,
      this.fullWidth = false, this.icon, this.color, this.textColor, this.outlined = false});

  @override
  Widget build(BuildContext context) {
    if (outlined) {
      return OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color ?? AppColors.secondary,
          side: BorderSide(color: color ?? AppColors.secondary),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: fullWidth ? const Size(double.infinity, 50) : null,
        ),
        child: _child(),
      );
    }
    return ElevatedButton(
      onPressed: loading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color ?? AppColors.secondary,
        foregroundColor: textColor ?? AppColors.white,
        minimumSize: fullWidth ? const Size(double.infinity, 50) : null,
      ),
      child: _child(),
    );
  }

  Widget _child() {
    if (loading) return const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white));
    if (icon != null) {
      return Row(mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(width: 8),
        Icon(icon, size: 18),
      ]);
    }
    return Text(label, style: const TextStyle(fontWeight: FontWeight.w700));
  }
}
