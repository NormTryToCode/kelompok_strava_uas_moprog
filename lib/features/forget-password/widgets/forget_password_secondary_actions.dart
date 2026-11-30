import 'package:flutter/material.dart';

class ForgetPasswordSecondaryActions extends StatelessWidget {
  final VoidCallback? onBackToLogin;

  const ForgetPasswordSecondaryActions({
    super.key,
    this.onBackToLogin,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onBackToLogin,
      icon: const Icon(Icons.arrow_back_rounded, size: 18),
      label: const Text(
        'Back to Login',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: Colors.white.withValues(alpha: 0.08),
        side: BorderSide(
          color: Colors.white.withValues(alpha: 0.45),
          width: 1.2,
        ),
        minimumSize: const Size(double.infinity, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
