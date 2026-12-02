class UnlockedBadgeRecord {
  final DateTime unlockedAt;
  final bool claimed;

  const UnlockedBadgeRecord({
    required this.unlockedAt,
    this.claimed = false,
  });

  factory UnlockedBadgeRecord.fromJson(Map<String, dynamic> json) {
    final rawDate = json['unlockedAt'];
    DateTime parsed = DateTime.now();
    if (rawDate is String) {
      parsed = DateTime.tryParse(rawDate) ?? DateTime.now();
    }
    return UnlockedBadgeRecord(
      unlockedAt: parsed,
      claimed: json['claimed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'unlockedAt': unlockedAt.toIso8601String(),
      'claimed': claimed,
    };
  }

  UnlockedBadgeRecord copyWith({DateTime? unlockedAt, bool? claimed}) {
    return UnlockedBadgeRecord(
      unlockedAt: unlockedAt ?? this.unlockedAt,
      claimed: claimed ?? this.claimed,
    );
  }
}

class AthleteBadgesState {
  final Map<String, UnlockedBadgeRecord> unlocked;
  final bool isLoaded;

  const AthleteBadgesState({
    this.unlocked = const <String, UnlockedBadgeRecord>{},
    this.isLoaded = false,
  });

  bool isUnlocked(String badgeId) => unlocked.containsKey(badgeId);

  bool isClaimed(String badgeId) => unlocked[badgeId]?.claimed ?? false;

  Set<String> get unlockedIds => unlocked.keys.toSet();

  Set<String> get claimedIds => unlocked.entries
      .where((entry) => entry.value.claimed)
      .map((entry) => entry.key)
      .toSet();

  AthleteBadgesState copyWith({
    Map<String, UnlockedBadgeRecord>? unlocked,
    bool? isLoaded,
  }) {
    return AthleteBadgesState(
      unlocked: unlocked ?? this.unlocked,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}
