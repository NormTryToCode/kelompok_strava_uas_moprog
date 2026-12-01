import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/pages/conversation_page.dart';
import 'package:kelompok_strava_uas_moprog/shared/providers/follow_provider.dart';

import '../../shared/widgets/athlete_avatar_widget.dart';
import '../providers/athlete_network_provider.dart';

class FollowersFollowingView extends ConsumerStatefulWidget {
  final int initialTabIndex;
  final VoidCallback onBack;
  final VoidCallback? onFindAthletes;

  const FollowersFollowingView({
    super.key,
    required this.initialTabIndex,
    required this.onBack,
    this.onFindAthletes,
  });

  @override
  ConsumerState<FollowersFollowingView> createState() =>
      _FollowersFollowingViewState();
}

class _FollowersFollowingViewState
    extends ConsumerState<FollowersFollowingView> {
  late int _activeTab;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTabIndex;
    Future.microtask(() {
      if (!mounted) return;
      unawaited(ref.read(followProvider.notifier).load());
    });
  }

  void _toggleFollow(String targetUid) {
    ref.read(followProvider.notifier).toggle(targetUid);
    final int nextFollowing = ref.read(followProvider).length;
    final int currentFollowers = ref.read(followersCountProvider);
    unawaited(
      syncFollowCountsToProfile(
        followingCount: nextFollowing,
        followersCount: currentFollowers,
      ),
    );
  }

  void _openDirectMessage(AthleteDirectoryEntry athlete) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ConversationPage(peerUid: athlete.uid, peerName: athlete.name),
      ),
    );
  }

  Widget _buildNetworkPill({required int index, required String label}) {
    final bool isSelected = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() {
            _activeTab = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: isSelected ? Styles.primaryGradient : null,
            borderRadius: BorderRadius.circular(14),
            boxShadow: isSelected
                ? Styles.glow(intensity: 0.25, blur: 10)
                : null,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: isSelected ? Styles.canvas : Styles.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isFollowingTab = (_activeTab == 0);
    final directoryAsync = ref.watch(athleteDirectoryProvider);
    final followersAsync = ref.watch(followersIdsProvider);
    final Set<String> followingIds = ref.watch(followProvider);
    final List<AthleteDirectoryEntry> followingList = ref.watch(
      followingProfilesProvider,
    );
    final List<AthleteDirectoryEntry> followersList = ref.watch(
      followersProfilesProvider,
    );

    final bool isLoading =
        directoryAsync.isLoading ||
        (!isFollowingTab && followersAsync.isLoading);
    final List<AthleteDirectoryEntry> activeList = isFollowingTab
        ? followingList
        : followersList;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Row(
            children: [
              GestureDetector(
                onTap: widget.onBack,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Styles.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Styles.borderStrong),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    color: Styles.textPrimary,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Athlete Network',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Styles.textPrimary,
                      ),
                    ),
                    Text(
                      'Training Partners & Connections',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Styles.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.onFindAthletes != null) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: widget.onFindAthletes,
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      gradient: Styles.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: Styles.glow(intensity: 0.28, blur: 12),
                    ),
                    child: const Icon(
                      Icons.person_add_alt_1_rounded,
                      color: Styles.canvas,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Styles.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Styles.borderStrong),
            ),
            child: Row(
              children: [
                _buildNetworkPill(
                  index: 0,
                  label: 'Following (${followingList.length})',
                ),
                _buildNetworkPill(
                  index: 1,
                  label: 'Followers (${followersList.length})',
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Styles.primaryLight),
                )
              : activeList.isNotEmpty
              ? ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: activeList.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final athlete = activeList[index];
                    final bool isCurrentlyFollowing = followingIds.contains(
                      athlete.uid,
                    );

                    return _AthleteConnectionCard(
                      athlete: athlete,
                      isFollowing: isCurrentlyFollowing,
                      onTap: () => _openDirectMessage(athlete),
                      onToggleFollow: () => _toggleFollow(athlete.uid),
                    );
                  },
                )
              : Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: Styles.surfaceElevated,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Styles.primary.withValues(alpha: 0.45),
                            ),
                            boxShadow: Styles.ambientGlow(),
                          ),
                          child: Icon(
                            isFollowingTab
                                ? Icons.group_add_rounded
                                : Icons.groups_rounded,
                            size: 42,
                            color: Styles.primaryLight,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          isFollowingTab
                              ? 'Not Following Anyone Yet'
                              : 'No Followers Yet',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18.5,
                            fontWeight: FontWeight.w800,
                            color: Styles.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isFollowingTab
                              ? 'Connect with fellow Stride athletes to follow their training runs and send direct messages.'
                              : 'Stay consistent and share your Athlete Pass card to grow your Stride pack.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: Styles.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          child: Container(
                            decoration: Styles.buttonDecoration(
                              radius: Radii.button,
                              withGlow: true,
                            ),
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                foregroundColor: Styles.canvas,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    Radii.button,
                                  ),
                                ),
                              ),
                              onPressed: () {
                                if (widget.onFindAthletes != null) {
                                  widget.onFindAthletes!();
                                } else {
                                  widget.onBack();
                                }
                              },
                              icon: const Icon(Icons.explore_rounded),
                              label: const Text(
                                'Discover Athletes',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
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
    );
  }
}

class _AthleteConnectionCard extends StatelessWidget {
  final AthleteDirectoryEntry athlete;
  final bool isFollowing;
  final VoidCallback onTap;
  final VoidCallback onToggleFollow;

  const _AthleteConnectionCard({
    required this.athlete,
    required this.isFollowing,
    required this.onTap,
    required this.onToggleFollow,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasCustomAvatar = athlete.avatarUrl.isNotEmpty;

    return Material(
      color: Styles.surface,
      borderRadius: BorderRadius.circular(Radii.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.card),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: Styles.borderStrong),
          ),
          child: Row(
            children: [
              hasCustomAvatar
                  ? Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: Styles.primaryGradient,
                      ),
                      child: AthleteAvatarWidget(
                        avatarPath: athlete.avatarUrl,
                        size: 44,
                      ),
                    )
                  : Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: Styles.coverFor(athlete.uid),
                        border: Border.all(
                          color: Styles.primaryLight.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Text(
                        athlete.initial,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Styles.textPrimary,
                        ),
                      ),
                    ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      athlete.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Styles.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      athlete.handleLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Styles.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              isFollowing
                  ? OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Styles.surfaceElevated,
                        foregroundColor: Styles.primaryLight,
                        side: const BorderSide(color: Styles.primary),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.chip),
                        ),
                      ),
                      onPressed: onToggleFollow,
                      child: const Text(
                        'Unfollow',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Styles.primary,
                        foregroundColor: Styles.textPrimary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.chip),
                        ),
                      ),
                      onPressed: onToggleFollow,
                      child: const Text(
                        'Follow Back',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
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
