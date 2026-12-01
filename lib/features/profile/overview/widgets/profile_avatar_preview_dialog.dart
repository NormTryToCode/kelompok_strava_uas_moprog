import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/app_brand.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';

import '../../edit_profile/models/athlete_profile_data.dart';
import '../../shared/services/profile_share_service.dart';
import '../../shared/services/profile_url_service.dart';
import '../../shared/utils/profile_snackbar_helper.dart';
import '../../shared/widgets/custom_image_network.dart';

class ProfileAvatarPreviewDialog extends StatelessWidget {
  final AthleteProfileData profileData;

  const ProfileAvatarPreviewDialog({super.key, required this.profileData});

  static const String _defaultAvatarUrl =
      'https://cdn-icons-png.flaticon.com/512/4140/4140048.png';

  @override
  Widget build(BuildContext context) {
    final String trimmedPath = profileData.avatarPath.trim();
    final bool isRemoteUrl =
        trimmedPath.toLowerCase().startsWith('http://') ||
        trimmedPath.toLowerCase().startsWith('https://');
    final bool hasLocalFile =
        !isRemoteUrl &&
        trimmedPath.isNotEmpty &&
        File(trimmedPath).existsSync();
    final String displayFirstName = profileData.firstName.trim().isNotEmpty
        ? profileData.firstName.trim()
        : 'Athlete';
    final ProfileUrlService urlService = ProfileUrlService();
    final fallbackAvatar = CustomImageNetwork(
      imageUrl: isRemoteUrl ? trimmedPath : _defaultAvatarUrl,
      fit: BoxFit.cover,
    );

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 296,
            height: 310,
            decoration: BoxDecoration(
              color: Styles.surface,
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(
                color: Styles.primary.withValues(alpha: 0.7),
                width: 2.0,
              ),
              boxShadow: Styles.glow(intensity: 0.35, blur: 28),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.card - 2),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  hasLocalFile
                      ? Image.file(
                          File(trimmedPath),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => fallbackAvatar,
                        )
                      : fallbackAvatar,
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Styles.canvas.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Styles.primaryLight),
                      ),
                      child: const Text(
                        '${AppBrand.wordmark} ATHLETE',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: Styles.primaryLight,
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 15.0,
                      ),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Color.fromARGB(235, 7, 6, 12),
                          ],
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayFirstName,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: Styles.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${profileData.city}, ${profileData.country}  •  ${normalizeAthleteSport(profileData.primarySport)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Styles.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Styles.surfaceElevated,
                  foregroundColor: Styles.textPrimary,
                  side: const BorderSide(color: Styles.borderStrong),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18.0,
                    vertical: 11.0,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.button),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text(
                  'Close',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Styles.primary,
                  foregroundColor: Styles.textPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18.0,
                    vertical: 11.0,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.button),
                  ),
                ),
                onPressed: () async {
                  final String url = ProfileShareHelper.buildProfileUrl(
                    profileData.fullName,
                  );
                  try {
                    await urlService.openUrl(url);
                  } catch (e) {
                    if (!context.mounted) return;
                    ProfileSnackbarHelper.showError(context, '$e');
                  }
                },
                icon: const Icon(Icons.link_rounded, size: 18),
                label: const Text(
                  'Web Pass',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
