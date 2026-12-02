enum BadgeMetricType {
  activities,
  distanceKm,
  streakDays;

  String toFirestoreValue() => switch (this) {
        BadgeMetricType.activities => 'activities',
        BadgeMetricType.distanceKm => 'distance_km',
        BadgeMetricType.streakDays => 'streak_days',
      };

  static BadgeMetricType fromFirestoreValue(String? raw) => switch (raw) {
        'distance_km' => BadgeMetricType.distanceKm,
        'streak_days' => BadgeMetricType.streakDays,
        _ => BadgeMetricType.activities,
      };
}

/// Defines a single badge or milestone stored in the Firestore `badges` catalog.
class BadgeDefinition {
  final String id;
  final String title;
  final String description;
  final String imageAsset;
  final String category; // 'runner' | 'milestone'
  final String tier; // 'Initiate' | 'Momentum' | 'Vanguard' | 'Titan' | 'Mythic'
  final BadgeMetricType metricType;
  final double targetValue;
  final int minStreakDays;
  final int? maxPaceSecPerKm;
  final String watermarkNumber;
  final int sortOrder;
  final bool isActive;

  const BadgeDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.imageAsset,
    required this.category,
    required this.tier,
    required this.metricType,
    required this.targetValue,
    this.minStreakDays = 0,
    this.maxPaceSecPerKm,
    this.watermarkNumber = '',
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory BadgeDefinition.fromJson(Map<String, dynamic> json) {
    return BadgeDefinition(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      imageAsset: json['imageAsset'] as String? ?? '',
      category: json['category'] as String? ?? 'runner',
      tier: json['tier'] as String? ?? 'Initiate',
      metricType: BadgeMetricType.fromFirestoreValue(
        json['metricType'] as String?,
      ),
      targetValue: (json['targetValue'] as num?)?.toDouble() ?? 1.0,
      minStreakDays: (json['minStreakDays'] as num?)?.toInt() ?? 0,
      maxPaceSecPerKm: (json['maxPaceSecPerKm'] as num?)?.toInt(),
      watermarkNumber: json['watermarkNumber'] as String? ?? '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'imageAsset': imageAsset,
      'category': category,
      'tier': tier,
      'metricType': metricType.toFirestoreValue(),
      'targetValue': targetValue,
      'minStreakDays': minStreakDays,
      'maxPaceSecPerKm': maxPaceSecPerKm,
      'watermarkNumber': watermarkNumber,
      'sortOrder': sortOrder,
      'isActive': isActive,
    };
  }
}
