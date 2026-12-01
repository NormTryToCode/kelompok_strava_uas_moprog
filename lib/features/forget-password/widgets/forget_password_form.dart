import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/widgets/auth_card.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/widgets/auth_header.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/widgets/auth_primary_button.dart';
import 'package:kelompok_strava_uas_moprog/features/forget-password/providers/forget_password_controller.dart';
import 'package:kelompok_strava_uas_moprog/features/forget-password/widgets/forget_password_email_field.dart';
import 'package:kelompok_strava_uas_moprog/features/forget-password/widgets/forget_password_secondary_actions.dart';
import 'package:kelompok_strava_uas_moprog/features/login/login_page.dart';

class ForgetPasswordForm extends ConsumerStatefulWidget {
  const ForgetPasswordForm({super.key});

  @override
  ConsumerState<ForgetPasswordForm> createState() =>
      _ForgetPasswordFormState();
}

class _ForgetPasswordFormState extends ConsumerState<ForgetPasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _handleResetResult(ForgetPasswordActionResult result) {
    if (!mounted) return;
    if (result.errorMessage != null) {
      _showErrorSnackBar(result.errorMessage!);
    }
  }

  Future<void> _submitResetLink() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final result = await ref
        .read(forgetPasswordControllerProvider.notifier)
        .sendResetLink(email: _emailController.text);
    _handleResetResult(result);
  }

  void _goToLogin() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(forgetPasswordControllerProvider);
    final controller = ref.read(forgetPasswordControllerProvider.notifier);

    return AuthCard(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AuthHeader(
              icon: state.isSent
                  ? Icons.mark_email_read_outlined
                  : Icons.lock_reset_rounded,
              title: state.isSent ? 'Check Your Email' : 'Forgot Password?',
              subtitle: state.isSent
                  ? "We've sent a password reset link to\n${state.submittedEmail}. Check your spam folder if it does not appear."
                  : "Enter your registered email address and we'll send you a link to reset your password.",
            ),
            const SizedBox(height: 24),
            if (!state.isSent) ...[
              ForgetPasswordEmailField(
                emailController: _emailController,
                onSubmitted: state.isBusy ? null : _submitResetLink,
              ),
              const SizedBox(height: 20),
              AuthPrimaryButton(
                label: 'Send Reset Link',
                isLoading: state.isLoading,
                onPressed: state.isBusy ? null : _submitResetLink,
              ),
            ] else ...[
              AuthPrimaryButton(
                label: 'Try Another Email',
                onPressed: controller.tryAnotherEmail,
              ),
            ],
            const SizedBox(height: 16),
            ForgetPasswordSecondaryActions(
              onBackToLogin: state.isBusy ? null : _goToLogin,
            ),
          ],
        ),
      ),
    );
  }
}
