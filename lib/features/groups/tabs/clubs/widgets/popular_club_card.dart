import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/club_model.dart';

class PopularClubCard extends StatelessWidget {
  final Club club;
  final VoidCallback onTap;
  final VoidCallback onJoinTap;

  const PopularClubCard({
    super.key,
    required this.club,
    required this.onTap,
    required this.onJoinTap,
  });

  @override
  Widget build(BuildContext context) {
    final coverColors = Styles.coverColors(club.id);
    final isJoined = club.isJoined;
    final hasCover = club.coverPath != null && club.coverPath!.isNotEmpty;
    final hasAvatar = club.avatarPath != null && club.avatarPath!.isNotEmpty;

    return Container(
      width: 240,
      decoration: Styles.cardDecoration(radius: Radii.card),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (hasCover)
            Positioned.fill(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(club.coverPath!),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Styles.surfaceHighlight.withValues(alpha: 0.45),
                          Styles.surface.withValues(alpha: 0.86),
                          Styles.canvas.withValues(alpha: 0.96),
                        ],
                        stops: const [0.0, 0.55, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            gradient: Styles.coverFor(club.id),
                            borderRadius: BorderRadius.circular(13),
                            boxShadow: Styles.glow(
                              color: coverColors.first,
                              intensity: 0.25,
                              blur: 14,
                            ),
                          ),
                          child: hasAvatar
                              ? Image.file(
                                  File(club.avatarPath!),
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Text(
                                    club.initials,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: Styles.textPrimary,
                                    ),
                                  ),
                                )
                              : Text(
                                  club.initials,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Styles.textPrimary,
                                  ),
                                ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Styles.surfaceElevated,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Styles.borderStrong),
                          ),
                          child: Text(
                            club.sport.name,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Styles.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      club.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Styles.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13.5,
                          color: Styles.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            club.location?.name ?? club.locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Styles.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const _MemberDots(),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            club.memberLabel.toLowerCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Styles.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      height: 38,
                      child: Material(
                        color: Colors.transparent,
                        child: Ink(
                          decoration: (isJoined || club.hasPendingRequest)
                              ? BoxDecoration(
                                  color: Styles.surfaceHighlight,
                                  borderRadius: BorderRadius.circular(
                                    Radii.chip,
                                  ),
                                  border: Border.all(
                                    color: Styles.borderGlow.withValues(
                                      alpha: 0.55,
                                    ),
                                  ),
                                )
                              : Styles.buttonDecoration(
                                  radius: Radii.chip,
                                  withGlow: false,
                                ),
                          child: InkWell(
                            onTap: onJoinTap,
                            borderRadius: BorderRadius.circular(Radii.chip),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isJoined
                                      ? Icons.check
                                      : club.hasPendingRequest
                                      ? Icons.schedule_rounded
                                      : club.isPrivate
                                      ? Icons.lock_outline
                                      : Icons.add,
                                  size: 16,
                                  color: (isJoined || club.hasPendingRequest)
                                      ? Styles.primaryLight
                                      : Styles.textPrimary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isJoined
                                      ? 'Joined'
                                      : club.hasPendingRequest
                                      ? 'Requested'
                                      : club.isPrivate
                                      ? 'Request to join'
                                      : 'Join club',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: (isJoined || club.hasPendingRequest)
                                        ? Styles.primaryLight
                                        : Styles.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberDots extends StatelessWidget {
  const _MemberDots();

  @override
  Widget build(BuildContext context) {
    const colors = [Styles.primaryLight, Styles.secondary, Styles.accent];
    return SizedBox(
      width: 38,
      height: 16,
      child: Stack(
        children: [
          for (var i = 0; i < colors.length; i++)
            Positioned(
              left: i * 10.0,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors[i],
                  border: Border.all(color: Styles.surface, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}