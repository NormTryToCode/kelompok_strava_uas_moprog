import 'package:flutter/material.dart';

class RegisterSecondaryActions extends StatelessWidget {
  final VoidCallback? onLoginTap;

  const RegisterSecondaryActions({
    super.key,
    this.onLoginTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onLoginTap,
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
      child: const Text(
        'Already have an account? Login',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
