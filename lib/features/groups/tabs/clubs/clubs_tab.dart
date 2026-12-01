import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/club_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/club_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/clubs/subfeatures/club_creation/club_creation_page.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/clubs/subfeatures/club_detail/club_detail_page.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/clubs/widgets/create_club_bar.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/clubs/widgets/popular_club_card.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/widgets/count_pill.dart';
import 'package:kelompok_strava_uas_moprog/features/search/search_page.dart';

enum _ClubCategoryFilter { all, running, cycling, multisport }

class ClubsTab extends ConsumerStatefulWidget {
  const ClubsTab({super.key});

  @override
  ConsumerState<ClubsTab> createState() => _ClubsTabState();
}

class _ClubsTabState extends ConsumerState<ClubsTab> {
  _ClubCategoryFilter _filter = _ClubCategoryFilter.all;

  Future<void> _onCreateClub() async {
    final created = await ClubCreationPage.open(context);
    if (created == null || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${created.name} created')),
    );
  }

  Future<void> _onTapPopularJoin(Club club) async {
    if (club.isJoined) {
      await ClubDetailPage.open(context, club);
      return;
    }

    final wasPending = club.hasPendingRequest;
    final joinedDirectly =
        await ref.read(clubsProvider.notifier).joinClub(club.id);
    if (!mounted) return;

    final message = joinedDirectly
        ? 'Joined ${club.name}'
        : wasPending
        ? 'Join request cancelled'
        : 'Join request sent to ${club.name}';

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  bool _matchesFilter(Club club) {
    switch (_filter) {
      case _ClubCategoryFilter.all:
        return true;
      case _ClubCategoryFilter.running:
        return club.sport.id == 'running' || club.sport.id == 'virtual-running';
      case _ClubCategoryFilter.cycling:
        return club.sport.id == 'cycling' || club.sport.id == 'e-biking';
      case _ClubCategoryFilter.multisport:
        return club.sport.id != 'running' &&
            club.sport.id != 'virtual-running' &&
            club.sport.id != 'cycling' &&
            club.sport.id != 'e-biking';
    }
  }

  @override
  Widget build(BuildContext context) {
    final clubsAsync = ref.watch(clubsProvider);
    final allClubs = clubsAsync.valueOrNull ?? const <Club>[];

    final popularClubs = allClubs.where((c) => !c.isOwner).toList();
    final yourClubs =
        allClubs.where((c) => c.isJoined && _matchesFilter(c)).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportH = constraints.maxHeight;
        final gridCols = constraints.maxWidth >= 600 ? 3 : 2;

        final popularH = (viewportH * 0.34).clamp(216.0, 246.0);
        final aboveYourClubsH =
            6 +
            72 +
            18 +
            24 +
            10 +
            popularH +
            22 +
            24 +
            10 +
            36 +
            12;
        final remainingH = viewportH - aboveYourClubsH - 12;
        final yourClubExtent = remainingH >= 340
            ? ((remainingH - 12) / 2).clamp(164.0, 192.0)
            : remainingH.clamp(168.0, 214.0);

        return ListView(
          padding: const EdgeInsets.fromLTRB(0, 6, 0, 28),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CreateClubBar(onCreate: _onCreateClub),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Popular near you',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Styles.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SearchPage(initialTab: 1),
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: Styles.primaryLight,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'See all',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 2),
                        Icon(Icons.chevron_right, size: 17),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (clubsAsync.isLoading && !clubsAsync.hasValue)
              SizedBox(
                height: popularH,
                child: const Center(
                  child: CircularProgressIndicator(color: Styles.primary),
                ),
              )
            else
              SizedBox(
                height: popularH,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: popularClubs.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, index) {
                    final club = popularClubs[index];
                    return PopularClubCard(
                      club: club,
                      onTap: () => ClubDetailPage.open(context, club),
                      onJoinTap: () => _onTapPopularJoin(club),
                    );
                  },
                ),
              ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Your clubs',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Styles.textPrimary,
                      ),
                    ),
                  ),
                  if (yourClubs.isNotEmpty) CountPill(count: yourClubs.length),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _FilterChipPill(
                    label: 'All',
                    selected: _filter == _ClubCategoryFilter.all,
                    onTap: () =>
                        setState(() => _filter = _ClubCategoryFilter.all),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipPill(
                    icon: Icons.directions_run,
                    label: 'Running',
                    selected: _filter == _ClubCategoryFilter.running,
                    onTap: () =>
                        setState(() => _filter = _ClubCategoryFilter.running),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipPill(
                    icon: Icons.directions_bike,
                    label: 'Cycling',
                    selected: _filter == _ClubCategoryFilter.cycling,
                    onTap: () =>
                        setState(() => _filter = _ClubCategoryFilter.cycling),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipPill(
                    label: 'Multisport',
                    selected: _filter == _ClubCategoryFilter.multisport,
                    onTap: () => setState(
                      () => _filter = _ClubCategoryFilter.multisport,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: yourClubs.isEmpty
                  ? _EmptyYourClubs(
                      isFiltered: _filter != _ClubCategoryFilter.all,
                      onResetFilter: () =>
                          setState(() => _filter = _ClubCategoryFilter.all),
                    )
                  : GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: yourClubs.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: gridCols,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: yourClubExtent,
                      ),
                      itemBuilder: (_, index) {
                        final club = yourClubs[index];
                        return _YourClubBentoCard(
                          club: club,
                          onTap: () => ClubDetailPage.open(context, club),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _YourClubBentoCard extends StatelessWidget {
  final Club club;
  final VoidCallback onTap;

  const _YourClubBentoCard({required this.club, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasCover = club.coverPath != null && club.coverPath!.isNotEmpty;
    final hasAvatar = club.avatarPath != null && club.avatarPath!.isNotEmpty;

    return Container(
      decoration: Styles.cardDecoration(radius: 16),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 54,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: Styles.coverFor(club.id),
                      ),
                    ),
                    if (hasCover)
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
                            Colors.transparent,
                            Styles.surface.withValues(alpha: 0.92),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: Styles.canvas.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Styles.borderStrong),
                        ),
                        child: Text(
                          club.isOwner
                              ? 'OWNER'
                              : (club.isAdmin ? 'ADMIN' : club.sport.name),
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Styles.primaryLight,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              gradient: Styles.coverFor(club.id),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: Styles.borderStrong),
                            ),
                            child: hasAvatar
                                ? Image.file(
                                    File(club.avatarPath!),
                                    width: 30,
                                    height: 30,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Text(
                                      club.initials,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Styles.textPrimary,
                                      ),
                                    ),
                                  )
                                : Text(
                                    club.initials,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Styles.textPrimary,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              club.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                                color: Styles.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        club.locationLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Styles.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          const Icon(
                            Icons.people_outline,
                            size: 13,
                            color: Styles.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              club.memberLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Styles.textSecondary,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 11,
                            color: Styles.primaryLight,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Styles.surfaceHighlight : Styles.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? Styles.primary : Styles.border,
          width: selected ? 1.3 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14.5,
                  color: selected ? Styles.primaryLight : Styles.textSecondary,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Styles.textPrimary : Styles.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyYourClubs extends StatelessWidget {
  final bool isFiltered;
  final VoidCallback onResetFilter;

  const _EmptyYourClubs({
    required this.isFiltered,
    required this.onResetFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: Styles.cardDecoration(radius: Radii.card),
      child: Column(
        children: [
          const Icon(
            Icons.groups_outlined,
            size: 38,
            color: Styles.primaryLight,
          ),
          const SizedBox(height: 10),
          Text(
            isFiltered ? 'No clubs in this category' : 'No clubs joined yet',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Styles.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isFiltered
                ? 'Try switching back to All to see your clubs.'
                : 'Create your own club above or join a popular one.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: Styles.textSecondary,
            ),
          ),
          if (isFiltered) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onResetFilter,
              style: TextButton.styleFrom(foregroundColor: Styles.primaryLight),
              child: const Text(
                'Show all clubs',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}