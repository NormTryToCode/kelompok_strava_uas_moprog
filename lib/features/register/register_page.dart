import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/widgets/auth_scaffold.dart';
import 'package:kelompok_strava_uas_moprog/features/register/widgets/register_widget.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const AuthScaffold(child: RegisterWidget());
  }
}
