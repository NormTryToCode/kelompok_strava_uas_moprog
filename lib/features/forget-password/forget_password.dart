import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/widgets/auth_scaffold.dart';
import 'package:kelompok_strava_uas_moprog/features/forget-password/widgets/forget_password_form.dart';

class ForgetPassword extends StatelessWidget {
  const ForgetPassword({super.key});


  @override
  Widget build(BuildContext context) {
    return const AuthScaffold(child: ForgetPasswordForm());
  }
}
