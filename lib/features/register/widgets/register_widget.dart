import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/widgets/auth_card.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/widgets/auth_header.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/widgets/auth_or_divider.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/widgets/auth_primary_button.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/widgets/google_auth_button.dart';
import 'package:kelompok_strava_uas_moprog/features/login/login_page.dart';
import 'package:kelompok_strava_uas_moprog/features/register/providers/register_controller.dart';
import 'package:kelompok_strava_uas_moprog/features/register/widgets/register_credentials_fields.dart';
import 'package:kelompok_strava_uas_moprog/features/register/widgets/register_secondary_actions.dart';
import 'package:kelompok_strava_uas_moprog/features/register/widgets/register_terms_sheet.dart';
import 'package:kelompok_strava_uas_moprog/shared/widgets/checkbox_widget.dart';

class RegisterWidget extends ConsumerStatefulWidget {
  const RegisterWidget({super.key});

  @override
  ConsumerState<RegisterWidget> createState() => _RegisterWidgetState();
}

class _RegisterWidgetState extends ConsumerState<RegisterWidget> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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

  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  void _showTermsSheet() => RegisterTermsSheet.show(context);

  void _handleAuthResult(RegisterActionResult result) {
    if (!mounted) return;
    if (result.didAuthenticate) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else if (result.errorMessage != null) {
      _showErrorSnackBar(result.errorMessage!);
    }
  }

  Future<void> _submitEmailRegister() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final result = await ref
        .read(registerControllerProvider.notifier)
        .signUpWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _nameController.text,
        );
    _handleAuthResult(result);
  }

  Future<void> _submitGoogleRegister() async {
    FocusScope.of(context).unfocus();
    final result = await ref
        .read(registerControllerProvider.notifier)
        .signInWithGoogle();
    _handleAuthResult(result);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registerControllerProvider);
    final controller = ref.read(registerControllerProvider.notifier);

    return AuthCard(
      child: Form(
        key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AuthHeader(
                    title: 'Register As New User',
                    subtitle: 'Start your first step with us.',
                  ),
                  const SizedBox(height: 24),
                  RegisterCredentialsFields(
                    emailController: _emailController,
                    nameController: _nameController,
                    passwordController: _passwordController,
                    confirmPasswordController: _confirmPasswordController,
                    onSubmitted: state.isBusy ? null : _submitEmailRegister,
                  ),
                  const SizedBox(height: 6),
                  Theme(
                    data: Theme.of(context)
                        .copyWith(visualDensity: VisualDensity.compact),
                    child: CheckBoxWidget(
                      checkBoxText: "I agree to the ",
                      linkText: "Terms & Services",
                      onLinkTap: _showTermsSheet,
                      value: state.agreedToTerms,
                      onChanged: controller.setAgreedToTerms,
                    ),
                  ),
                  const SizedBox(height: 18),
                  AuthPrimaryButton(
                    label: 'Register',
                    isLoading: state.isRegisterLoading,
                    onPressed: state.isBusy ? null : _submitEmailRegister,
                  ),
                  const SizedBox(height: 20),
                  const AuthOrDivider(),
                  const SizedBox(height: 20),
                  GoogleAuthButton(
                    label: 'Register with Google',
                    isLoading: state.isGoogleLoading,
                    onPressed: state.isBusy ? null : _submitGoogleRegister,
                  ),
                  const SizedBox(height: 16),
                  RegisterSecondaryActions(
                    onLoginTap: state.isBusy ? null : _goToLogin,
                  ),
                ],
              ),
      ),
    );
  }
}
