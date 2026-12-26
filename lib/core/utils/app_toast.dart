import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum ToastType { success, info, error }

class AppToast {
  static void show(
    BuildContext context,
    String message, {
    ToastType type = ToastType.success,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final color = switch (type) {
      ToastType.success => AppColors.mint,
      ToastType.error => AppColors.rose,
      ToastType.info => AppColors.primary,
    };

    final icon = switch (type) {
      ToastType.success => Icons.check_circle_rounded,
      ToastType.error => Icons.error_rounded,
      ToastType.info => Icons.info_rounded,
    };

    final isDark = Theme.of(context).brightness == Brightness.dark;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isDark ? const Color(0xFF232634) : const Color(0xFF1A1C29),
          elevation: 6,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: color.withValues(alpha: 0.35), width: 1),
          ),
          duration: const Duration(milliseconds: 2200),
          content: Row(
            children: [
              Icon(icon, color: color, size: 19),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
