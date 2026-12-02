import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/challenge_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/club_creation_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/challenge_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/challenges/challenge_detail_page.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/challenges/widgets/challenge_badge_emblem.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/challenges/widgets/challenge_swipe_deck.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/utils/event_date_format.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/widgets/count_pill.dart';

class ChallengesTab extends ConsumerStatefulWidget {
  const ChallengesTab({super.key});

  @override
  ConsumerState<ChallengesTab> createState() => _ChallengesTabState();
}

class _ChallengesTabState extends ConsumerState<ChallengesTab> {
  String? _selectedSportId;
  String? _spotlightId;
  bool _gridMode = false;

  @override
  Widget build(BuildContext context) {
    final challengesAsync = ref.watch(challengesProvider);
    if (challengesAsync.isLoading && !challengesAsync.hasValue) {
      return const Center(
        child: CircularProgressIndicator(color: Styles.primary),
      );
    }

    final allChallenges = challengesAsync.valueOrNull ?? const <Challenge>[];
    if (_spotlightId == null && allChallenges.isNotEmpty) {
      _spotlightId =
          allChallenges[math.Random().nextInt(allChallenges.length)].id;
    }

    final spotlight = allChallenges.isEmpty
        ? null
        : allChallenges.firstWhere(
            (c) => c.id == _spotlightId,
            orElse: () => allChallenges.first,
          );

    final filtered = _selectedSportId == null
        ? allChallenges
        : allChallenges
              .where(
                (c) =>
                    c.qualifyingSportIds.contains(_selectedSportId) ||
                    c.qualifyingSportIds.contains(ClubSport.allSports.id),
              )
              .toList();
    final joined = allChallenges.where((c) => c.isJoined).toList();

    final filterSports = [
      (null, 'All', Icons.auto_awesome_outlined),
      ('running', 'Run', Icons.directions_run),
      ('cycling', 'Ride', Icons.directions_bike),
      ('swimming', 'Swim', Icons.pool),
      ('walking', 'Walk', Icons.directions_walk),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportH = constraints.maxHeight;
        final gridCols = constraints.maxWidth >= 600 ? 3 : 2;
        final activeCardWidth = (constraints.maxWidth * 0.72).clamp(
          224.0,
          290.0,
        );

        final aboveDiscoverH =
            6 +
            (joined.isNotEmpty ? (24 + 10 + 78 + 16) : 0) +
            (spotlight != null ? (82 + 14) : 0) +
            (36 + 16) +
            (30 + 12);
        final remainingH = viewportH - aboveDiscoverH - 22;
        final deckHeight = (remainingH - 18).clamp(296.0, 352.0);
        final challengeGridExtent = remainingH >= 360
            ? ((remainingH - 12) / 2).clamp(176.0, 204.0)
            : remainingH.clamp(182.0, 220.0);

        return ListView(
          padding: const EdgeInsets.fromLTRB(0, 6, 0, 28),
          children: [
            if (joined.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Active Challenges',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Styles.textPrimary,
                        ),
                      ),
                    ),
                    CountPill(count: joined.length),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 78,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: joined.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, index) {
                    final ch = joined[index];
                    return SizedBox(
                      width: joined.length == 1
                          ? constraints.maxWidth - 32
                          : activeCardWidth,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => ChallengeDetailPage.open(context, ch),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: Styles.cardDecoration(
                              radius: 16,
                              borderColor: Styles.borderGlow.withValues(
                                alpha: 0.45,
                              ),
                            ),
                            child: Row(
                              children: [
                                ChallengeBadgeEmblem(
                                  code: ch.reward.badgeCode,
                                  seedId: ch.id,
                                  sportIcon: ch.qualifyingSports.isNotEmpty
                                      ? ch.qualifyingSports.first.icon
                                      : ClubSport.allSports.icon,
                                  size: 46,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ch.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: Styles.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${formatChallengeTarget(ch)} \u00b7 ${ch.organizingClubName}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Styles.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color: Styles.primaryLight,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (spotlight != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _SpotlightChallengeCard(
                  challenge: spotlight,
                  onTap: () => ChallengeDetailPage.open(context, spotlight),
                  onToggleJoin: () => ref
                      .read(challengesProvider.notifier)
                      .toggleJoin(spotlight.id),
                ),
              ),
              const SizedBox(height: 14),
            ],
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: filterSports.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final item = filterSports[index];
                  final selected = _selectedSportId == item.$1;
                  return Material(
                    color: selected ? Styles.surfaceHighlight : Styles.surface,
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: selected ? Styles.primary : Styles.border,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => setState(() => _selectedSportId = item.$1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        child: Row(
                          children: [
                            Icon(
                              item.$3,
                              size: 14.5,
                              color: selected
                                  ? Styles.primaryLight
                                  : Styles.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              item.$2,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? Styles.textPrimary
                                    : Styles.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Discover Challenges',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Styles.textPrimary,
                      ),
                    ),
                  ),
                  _ViewModeToggle(
                    isGrid: _gridMode,
                    onChanged: (v) => setState(() => _gridMode = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: filtered.isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(24),
                      decoration: Styles.cardDecoration(radius: Radii.card),
                      child: const Center(
                        child: Text(
                          'No challenges for this sport yet.',
                          style: TextStyle(color: Styles.textSecondary),
                        ),
                      ),
                    )
                  : _gridMode
                  ? GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: gridCols,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: challengeGridExtent,
                      ),
                      itemBuilder: (_, index) {
                        final ch = filtered[index];
                        return _ChallengeBentoCard(
                          challenge: ch,
                          onOpen: () => ChallengeDetailPage.open(context, ch),
                          onToggleJoin: () => ref
                              .read(challengesProvider.notifier)
                              .toggleJoin(ch.id),
                        );
                      },
                    )
                  : ChallengeSwipeDeck(
                      challenges: filtered,
                      height: deckHeight,
                      onOpenDetail: (ch) =>
                          ChallengeDetailPage.open(context, ch),
                      onToggleJoin: (ch) => ref
                          .read(challengesProvider.notifier)
                          .toggleJoin(ch.id),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ViewModeToggle extends StatelessWidget {
  final bool isGrid;
  final ValueChanged<bool> onChanged;

  const _ViewModeToggle({required this.isGrid, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Styles.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Styles.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToggleIcon(
            icon: Icons.style_outlined,
            selected: !isGrid,
            onTap: () => onChanged(false),
          ),
          const SizedBox(width: 2),
          _ToggleIcon(
            icon: Icons.grid_view_rounded,
            selected: isGrid,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _ToggleIcon extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleIcon({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Styles.surfaceHighlight : Colors.transparent,
      borderRadius: BorderRadius.circular(7),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 16,
            color: selected ? Styles.primaryLight : Styles.textMuted,
          ),
        ),
      ),
    );
  }
}

class _ChallengeBentoCard extends StatelessWidget {
  final Challenge challenge;
  final VoidCallback onOpen;
  final VoidCallback onToggleJoin;

  const _ChallengeBentoCard({
    required this.challenge,
    required this.onOpen,
    required this.onToggleJoin,
  });

  @override
  Widget build(BuildContext context) {
    final primarySport = challenge.qualifyingSports.isNotEmpty
        ? challenge.qualifyingSports.first
        : ClubSport.allSports;

    return Container(
      decoration: Styles.cardDecoration(
        radius: 16,
        borderColor: challenge.isJoined
            ? Styles.borderGlow.withValues(alpha: 0.55)
            : Styles.border,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ChallengeBadgeEmblem(
                      code: challenge.reward.badgeCode,
                      seedId: challenge.id,
                      sportIcon: primarySport.icon,
                      size: 44,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Styles.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Styles.borderStrong),
                      ),
                      child: Text(
                        formatChallengeTarget(challenge),
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Styles.primaryLight,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  challenge.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: Styles.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  challenge.organizingClubName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Styles.textSecondary,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 32,
                  child: FilledButton(
                    onPressed: onToggleJoin,
                    style: FilledButton.styleFrom(
                      backgroundColor: challenge.isJoined
                          ? Styles.surfaceHighlight
                          : Styles.primary,
                      foregroundColor: Styles.textPrimary,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: challenge.isJoined
                            ? const BorderSide(color: Styles.primary)
                            : BorderSide.none,
                      ),
                    ),
                    child: Text(
                      challenge.isJoined ? 'Joined' : 'Join',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotlightChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final VoidCallback onTap;
  final VoidCallback onToggleJoin;

  const _SpotlightChallengeCard({
    required this.challenge,
    required this.onTap,
    required this.onToggleJoin,
  });

  @override
  Widget build(BuildContext context) {
    final primarySport = challenge.qualifyingSports.isNotEmpty
        ? challenge.qualifyingSports.first
        : ClubSport.allSports;

    return Container(
      decoration: Styles.cardDecoration(
        radius: 16,
        highlighted: true,
        withGlow: false,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ChallengeBadgeEmblem(
                  code: challenge.reward.badgeCode,
                  seedId: challenge.id,
                  sportIcon: primarySport.icon,
                  size: 50,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome,
                            size: 11.5,
                            color: Styles.primaryLight,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'FEATURED \u00b7 Ends ${formatDate(challenge.endDate).split(',').first}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              color: Styles.primaryLight,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        challenge.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Styles.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatChallengeTarget(challenge)} \u00b7 ${challenge.organizingClubName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Styles.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: onToggleJoin,
                  style: FilledButton.styleFrom(
                    backgroundColor: challenge.isJoined
                        ? Styles.surfaceHighlight
                        : Styles.primary,
                    foregroundColor: Styles.textPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.chip),
                      side: challenge.isJoined
                          ? const BorderSide(color: Styles.primary)
                          : BorderSide.none,
                    ),
                  ),
                  child: Text(
                    challenge.isJoined ? 'Joined' : 'Join',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
