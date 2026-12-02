import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/database/storage_user_id.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/utils/activity_format.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_review_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/record_sport_catalog.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/pages/conversation_page.dart';
import 'package:kelompok_strava_uas_moprog/shared/providers/follow_provider.dart';

/// Read-only public profile & visible recorded activities for another athlete.
class PublicAthleteProfilePage extends ConsumerStatefulWidget {
  final String userId;
  final String displayName;
  final String? photoUrl;

  const PublicAthleteProfilePage({
    super.key,
    required this.userId,
    required this.displayName,
    this.photoUrl,
  });

  @override
  ConsumerState<PublicAthleteProfilePage> createState() =>
      _PublicAthleteProfilePageState();
}

class _PublicAthleteProfilePageState
    extends ConsumerState<PublicAthleteProfilePage> {
  List<RecordedActivityModel> _activities = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadActivities);
  }

  Future<void> _loadActivities() async {
    final isFollowing = ref.read(followProvider).contains(widget.userId);
    final loaded = await ref
        .read(recordedActivitiesProvider.notifier)
        .fetchPublicByUser(widget.userId, isFollowing: isFollowing);
    if (!mounted) return;
    setState(() {
      _activities = loaded;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isFollowing = ref.watch(followProvider).contains(widget.userId);
    final isSelf = widget.userId == resolveStorageUserId();
    final totalKm = _activities.fold<double>(
      0,
      (sum, item) => sum + item.distanceKm,
    );

    return Scaffold(
      backgroundColor: Styles.canvas,
      appBar: AppBar(
        backgroundColor: Styles.canvas,
        foregroundColor: Styles.textPrimary,
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.displayName,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadActivities,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Styles.surface,
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: Styles.borderStrong),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Styles.surfaceHighlight,
                        foregroundColor: Styles.primaryLight,
                        child: Text(
                          widget.displayName.trim().isEmpty
                              ? 'S'
                              : widget.displayName.trim()[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Styles.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isSelf
                                  ? 'Your Public View'
                                  : (isFollowing
                                        ? 'Following'
                                        : 'Stride Athlete'),
                              style: const TextStyle(
                                color: Styles.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _ProfileStatTile(
                          label: 'Public Activities',
                          value: '${_activities.length}',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ProfileStatTile(
                          label: 'Total Distance',
                          value: '${totalKm.toStringAsFixed(1)} km',
                        ),
                      ),
                    ],
                  ),
                  if (!isSelf) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () async {
                              ref
                                  .read(followProvider.notifier)
                                  .toggle(widget.userId);
                              await _loadActivities();
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: isFollowing
                                  ? Styles.surfaceElevated
                                  : Styles.primary,
                              foregroundColor: isFollowing
                                  ? Styles.textPrimary
                                  : Styles.canvas,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  Radii.button,
                                ),
                              ),
                            ),
                            icon: Icon(
                              isFollowing
                                  ? Icons.check_rounded
                                  : Icons.person_add_alt_1_rounded,
                              size: 18,
                            ),
                            label: Text(isFollowing ? 'Following' : 'Follow'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ConversationPage(
                                  peerUid: widget.userId,
                                  peerName: widget.displayName,
                                ),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Styles.primaryLight,
                              side: const BorderSide(
                                color: Styles.borderStrong,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  Radii.button,
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('Chat'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'PUBLIC ACTIVITIES',
              style: TextStyle(
                color: Styles.primaryLight,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_activities.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Styles.surface,
                  borderRadius: BorderRadius.circular(Radii.card),
                  border: Border.all(color: Styles.border),
                ),
                child: const Text(
                  'No public activities shared yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Styles.textSecondary, fontSize: 13.5),
                ),
              )
            else
              for (final activity in _activities) ...[
                _PublicActivityCard(
                  activity: activity,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ActivityReviewPage(
                        activityId: activity.id,
                        initialActivity: activity,
                        readOnly: true,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _ProfileStatTile extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileStatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Styles.fieldFill,
        borderRadius: BorderRadius.circular(Radii.field),
        border: Border.all(color: Styles.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Styles.textSecondary, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Styles.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PublicActivityCard extends StatelessWidget {
  final RecordedActivityModel activity;
  final VoidCallback onTap;

  const _PublicActivityCard({required this.activity, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final sport = RecordSportCatalog.byName(activity.sportName);
    return Material(
      key: Key('public_activity_card_${activity.id}'),
      color: Styles.surface,
      borderRadius: BorderRadius.circular(Radii.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.card),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: Styles.borderStrong),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Styles.surfaceHighlight,
                  borderRadius: BorderRadius.circular(Radii.chip),
                ),
                child: Icon(sport.icon, color: Styles.primaryLight, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.effectiveTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${activity.sportName} • ${formatDate(activity.startedAt)}',
                      style: const TextStyle(
                        color: Styles.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      activity.isStrengthActivity
                          ? '${activity.trainedMuscles.length} muscles • ${formatDuration(activity.movingTime)}'
                          : '${activity.distanceKm.toStringAsFixed(2)} km • ${formatDuration(activity.movingTime)}',
                      style: const TextStyle(
                        color: Styles.primaryLight,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Styles.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
