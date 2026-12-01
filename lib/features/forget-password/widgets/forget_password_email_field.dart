import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/utils/auth_validators.dart';
import 'package:kelompok_strava_uas_moprog/shared/widgets/auth_text_field.dart';

class ForgetPasswordEmailField extends StatelessWidget {
  final TextEditingController emailController;
  final VoidCallback? onSubmitted;

  const ForgetPasswordEmailField({
    super.key,
    required this.emailController,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: AuthTextField(
        controller: emailController,
        hintText: 'Enter your email',
        prefixIcon: Icons.email_outlined,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.email],
        onFieldSubmitted: (_) => onSubmitted?.call(),
        validator: AuthValidators.email,
      ),
    );
  }
}
