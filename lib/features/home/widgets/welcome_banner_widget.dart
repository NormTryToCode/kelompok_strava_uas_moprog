import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_providers.dart';
import 'package:kelompok_strava_uas_moprog/features/creators/page.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/edit_profile/models/athlete_profile_data.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/edit_profile/providers/athlete_profile_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/shared/widgets/athlete_avatar_widget.dart';
import 'package:kelompok_strava_uas_moprog/features/home/data/welcome_quotes_data.dart';

class WelcomeBannerWidget extends ConsumerWidget {
  const WelcomeBannerWidget({super.key});

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  String _resolveDisplayName(AthleteProfileData profile, User? user) {
    final profileName = profile.firstName.trim();
    if (profileName.isNotEmpty && profileName != 'Stride Athlete') {
      return profileName;
    }
    final authName = user?.displayName?.trim();
    if (authName != null && authName.isNotEmpty) {
      return authName;
    }
    final email = user?.email?.trim();
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return profileName.isNotEmpty ? profileName : 'Runner';
  }

  String _resolveAvatarPath(AthleteProfileData profile, User? user) {
    final profileAvatar = profile.avatarPath.trim();
    if (profileAvatar.isNotEmpty) {
      return profileAvatar;
    }
    return user?.photoURL?.trim() ?? '';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(athleteProfileProvider);
    final authUser = ref.watch(authStateProvider).valueOrNull;
    final userName = _resolveDisplayName(profile, authUser);
    final avatarPath = _resolveAvatarPath(profile, authUser);
    final bool isDonator = profile.donator;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: isDonator
                ? Styles.linearGradient(
                    colors: const [Styles.warning, Styles.primaryLight],
                  )
                : Styles.primaryGradient,
            boxShadow: isDonator
                ? Styles.glow(color: Styles.warning, intensity: 0.35, blur: 14)
                : Styles.glow(intensity: 0.3, blur: 14),
          ),
          child: AthleteAvatarWidget(avatarPath: avatarPath, size: 50),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _timeGreeting(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Styles.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "${userName}, ${getRandomQuote()}",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Styles.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isDonator
                ? Styles.warning.withValues(alpha: 0.16)
                : Styles.surfaceHighlight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDonator
                  ? Styles.warning.withValues(alpha: 0.55)
                  : Styles.borderStrong,
            ),
            boxShadow: isDonator
                ? Styles.glow(color: Styles.warning, intensity: 0.22, blur: 12)
                : null,
          ),
          child: ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CreatorPage()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isDonator
                  ? Styles.warning.withValues(alpha: 0.16)
                  : Styles.surfaceHighlight,
              foregroundColor: isDonator ? Styles.warning : Styles.primaryLight,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDonator
                      ? Icons.workspace_premium_rounded
                      : Icons.bolt_rounded,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  isDonator ? 'DONATOR' : 'READY',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
