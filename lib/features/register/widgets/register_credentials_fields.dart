import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/utils/auth_validators.dart';
import 'package:kelompok_strava_uas_moprog/shared/widgets/auth_text_field.dart';

class RegisterCredentialsFields extends StatelessWidget {
  final TextEditingController emailController;
  final TextEditingController nameController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final VoidCallback? onSubmitted;

  const RegisterCredentialsFields({
    super.key,
    required this.emailController,
    required this.nameController,
    required this.passwordController,
    required this.confirmPasswordController,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AuthTextField(
            controller: emailController,
            hintText: 'Email (e.g. cake@gmail.com)',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator: AuthValidators.email,
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: nameController,
            hintText: 'Full Name',
            prefixIcon: Icons.person_outline,
            autofillHints: const [AutofillHints.name],
            validator: AuthValidators.fullName,
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: passwordController,
            hintText: 'Password',
            prefixIcon: Icons.lock_outline,
            isPassword: true,
            autofillHints: const [AutofillHints.newPassword],
            validator: (value) => AuthValidators.password(
              value,
              emptyMessage: 'Please enter a password',
            ),
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: confirmPasswordController,
            hintText: 'Confirm Password',
            prefixIcon: Icons.lock_reset_outlined,
            isPassword: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onFieldSubmitted: (_) => onSubmitted?.call(),
            validator: (value) => AuthValidators.confirmPassword(
              value,
              password: passwordController.text,
            ),
          ),
        ],
      ),
    );
  }
}
