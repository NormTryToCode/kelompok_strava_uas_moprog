import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/database/storage_user_id.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_providers.dart';
import 'package:kelompok_strava_uas_moprog/shared/providers/follow_provider.dart';
import 'package:kelompok_strava_uas_moprog/shared/providers/follow_store.dart';

@immutable
class AthleteDirectoryEntry {
  final String uid;
  final String name;
  final String username;
  final String avatarUrl;
  final String primarySport;
  final String city;

  const AthleteDirectoryEntry({
    required this.uid,
    required this.name,
    required this.username,
    this.avatarUrl = '',
    this.primarySport = '',
    this.city = '',
  });

  String get handleLabel =>
      username.isNotEmpty ? '@$username' : 'Stride Athlete';

  String get initial =>
      name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

  factory AthleteDirectoryEntry.fromFirestore(
    String docId,
    Map<String, dynamic> data,
  ) {
    final String first = (data['firstName'] as String? ?? '').trim();
    final String last = (data['lastName'] as String? ?? '').trim();
    final String email = (data['email'] as String? ?? '').trim();
    final String handle = email.contains('@')
        ? email.split('@').first.toLowerCase()
        : '';
    final String combined = [first, last].where((s) => s.isNotEmpty).join(' ');

    bool isRemoteUrl(String value) {
      final lower = value.toLowerCase();
      return lower.startsWith('http://') || lower.startsWith('https://');
    }

    final String rawPhotoUrl = (data['photoUrl'] as String? ?? '').trim();
    final String rawAvatarPath = (data['avatarPath'] as String? ?? '').trim();
    final String resolvedRemotePhoto = isRemoteUrl(rawPhotoUrl)
        ? rawPhotoUrl
        : (isRemoteUrl(rawAvatarPath) ? rawAvatarPath : '');

    return AthleteDirectoryEntry(
      uid: docId,
      name: combined.isNotEmpty
          ? combined
          : (handle.isNotEmpty ? handle : 'Stride Athlete'),
      username: handle,
      avatarUrl: resolvedRemotePhoto,
      primarySport: (data['primarySport'] as String? ?? '').trim(),
      city: (data['city'] as String? ?? '').trim(),
    );
  }
}

final athleteDirectoryProvider = StreamProvider((ref) {
  ref.watch(authStateProvider);
  return FirebaseFirestore.instance
      .collection('athlete_profiles')
      .snapshots()
      .map((snapshot) {
        final Map<String, AthleteDirectoryEntry> directory = {};
        for (final doc in snapshot.docs) {
          final data = doc.data();
          if (data['deletedAt'] != null) continue;
          directory[doc.id] = AthleteDirectoryEntry.fromFirestore(doc.id, data);
        }
        return directory;
      });
});

final followersIdsProvider = StreamProvider<Set<String>>((ref) {
  final authUser = ref.watch(authStateProvider).valueOrNull;
  final String myUid = (authUser?.uid.trim().isNotEmpty ?? false)
      ? authUser!.uid.trim()
      : resolveStorageUserId();

  if (myUid == defaultStorageUserId) {
    return Stream.value(const <String>{});
  }

  return FirebaseFirestore.instance
      .collection(FirestoreFollowStore.collectionName)
      .where('ids', arrayContains: myUid)
      .snapshots()
      .map((snapshot) {
        return snapshot.docs
            .map((doc) => doc.id)
            .where((id) => id != myUid)
            .toSet();
      });
});

final followingProfilesProvider = Provider<List<AthleteDirectoryEntry>>((ref) {
  final Set<String> followingIds = ref.watch(followProvider);
  final Map<String, AthleteDirectoryEntry> directory =
      ref.watch(athleteDirectoryProvider).valueOrNull ?? const {};

  final List<AthleteDirectoryEntry> result = [];
  for (final id in followingIds) {
    final entry = directory[id];
    if (entry != null) {
      result.add(entry);
    }
  }
  result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return result;
});

final followersProfilesProvider = Provider<List<AthleteDirectoryEntry>>((ref) {
  final Set<String> followerIds =
      ref.watch(followersIdsProvider).valueOrNull ?? const <String>{};
  final Map<String, AthleteDirectoryEntry> directory =
      ref.watch(athleteDirectoryProvider).valueOrNull ?? const {};

  final List<AthleteDirectoryEntry> result = [];
  for (final id in followerIds) {
    final entry = directory[id];
    if (entry != null) {
      result.add(entry);
    }
  }
  result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return result;
});

final followersCountProvider = Provider<int>((ref) {
  return ref.watch(followersProfilesProvider).length;
});

final resolvedFollowingCountProvider = Provider<int>((ref) {
  final directoryAsync = ref.watch(athleteDirectoryProvider);
  if (directoryAsync.hasValue) {
    return ref.watch(followingProfilesProvider).length;
  }
  return ref.watch(followingCountProvider);
});

Future<void> syncFollowCountsToProfile({
  required int followingCount,
  required int followersCount,
}) async {
  final String uid = resolveStorageUserId();
  if (uid == defaultStorageUserId) return;
  try {
    await FirebaseFirestore.instance
        .collection('athlete_profiles')
        .doc(uid)
        .set({
          'followingCount': followingCount,
          'followersCount': followersCount,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true))
        .timeout(const Duration(seconds: 8));
  } catch (_) {}
}
