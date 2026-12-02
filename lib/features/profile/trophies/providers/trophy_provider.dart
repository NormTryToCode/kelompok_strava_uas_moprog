import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/providers/badge_provider.dart';

import '../models/trophy_badge.dart';

final trophyListProvider = FutureProvider<List<TrophyBadge>>((ref) async {
  final catalog = await ref.watch(badgeCatalogProvider.future);
  return catalog
      .where((badge) => badge.category == 'milestone')
      .map(
        (badge) => TrophyBadge(
          id: badge.id,
          title: badge.title,
          watermarkNumber: badge.watermarkNumber,
          requiredActivities: badge.targetValue.round(),
          description: badge.description,
          tier: badge.tier,
        ),
      )
      .toList();
});

final claimedTrophiesProvider =
    NotifierProvider<ClaimedTrophiesNotifier, Set<String>>(
      ClaimedTrophiesNotifier.new,
    );

class ClaimedTrophiesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    return ref.watch(athleteBadgesProvider).claimedIds;
  }

  Future<void> toggleClaim(String badgeId) async {
    await ref.read(athleteBadgesProvider.notifier).toggleClaim(badgeId);
  }
}
