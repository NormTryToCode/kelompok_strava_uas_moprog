import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/models/badge_definition.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/models/badge_progress.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/providers/badge_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/home/widgets/home_section_header.dart';
import 'package:kelompok_strava_uas_moprog/shared/widgets/horizontal_carousel.dart';

class BadgesSection extends ConsumerWidget {
  const BadgesSection({super.key});

  String _formatProgressText(BadgeProgress entry) {
    final badge = entry.badge;
    switch (badge.metricType) {
      case BadgeMetricType.activities:
        final current = entry.currentValue.round();
        final target = badge.targetValue.round();
        final unit = target == 1 ? 'run' : 'runs';
        return '$current / $target $unit';
      case BadgeMetricType.distanceKm:
        final current = entry.currentValue.toStringAsFixed(1);
        final target = badge.targetValue.toStringAsFixed(0);
        return '$current / $target km';
      case BadgeMetricType.streakDays:
        final current = entry.currentValue.round();
        final target = badge.targetValue.round();
        return '$current / $target days';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badges = ref.watch(homeBadgesProvider);
    ref.watch(athleteBadgesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        const HomeSectionHeader(
          title: 'Badges',
          subtitle: 'Milestones & achievements',
        ),
        HorizontalCarousel.cards(
          items: badges,
          height: 220,
          viewportFraction: 0.62,
          bordered: true,
          cardBuilder: (context, entry) => _BadgeCard(
            title: entry.badge.title,
            image: entry.badge.imageAsset,
            progress: entry.progress.clamp(0.0, 1.0),
            isUnlocked: entry.isUnlocked,
            onTap: () => _showBadgeDetailModal(context, entry),
          ),
        ),
      ],
    );
  }

  void _showBadgeDetailModal(BuildContext context, BadgeProgress entry) {
    final badge = entry.badge;
    final progress = entry.progress.clamp(0.0, 1.0);
    final isUnlocked = entry.isUnlocked;
    final percent = (progress * 100).round();
    final progressText = _formatProgressText(entry);

    showModalBottomSheet(
      context: context,
      backgroundColor: Styles.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Styles.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Image.asset(
              badge.imageAsset,
              height: 115,
              width: 115,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.emoji_events_rounded,
                size: 80,
                color: Styles.primaryLight,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              badge.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Styles.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: (isUnlocked ? Styles.success : Styles.primary)
                    .withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: (isUnlocked ? Styles.success : Styles.primary)
                      .withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                isUnlocked ? 'Unlocked' : 'In Progress • $percent%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isUnlocked ? Styles.success : Styles.primaryLight,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Styles.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Styles.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'How to Get',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Styles.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    badge.description,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: Styles.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Progress',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Styles.textSecondary,
                        ),
                      ),
                      Text(
                        progressText,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isUnlocked
                              ? Styles.success
                              : Styles.primaryLight,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: Styles.surfaceHighlight,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isUnlocked ? Styles.success : Styles.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  final String title;
  final String image;
  final double progress;
  final bool isUnlocked;
  final VoidCallback onTap;

  const _BadgeCard({
    required this.title,
    required this.image,
    required this.progress,
    required this.isUnlocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = isUnlocked ? Styles.success : Styles.primaryLight;
    final statusText = isUnlocked ? 'Unlocked' : '${(progress * 100).round()}%';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: Styles.radialGlow(
                              color: isUnlocked
                                  ? Styles.success
                                  : Styles.primary,
                              intensity: 0.24,
                            ),
                          ),
                        ),
                        Image.asset(image, fit: BoxFit.contain),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Styles.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 4,
                      backgroundColor: Styles.surfaceHighlight,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isUnlocked ? Styles.success : Styles.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: isUnlocked
                    ? Styles.success.withValues(alpha: 0.16)
                    : Styles.surfaceHighlight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isUnlocked
                      ? Styles.success.withValues(alpha: 0.45)
                      : Styles.borderStrong,
                ),
              ),
              child: Text(
                statusText,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
