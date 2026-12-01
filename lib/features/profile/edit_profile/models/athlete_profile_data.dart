import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

String normalizeAthleteSport(String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'berlari':
    case 'running':
      return 'Running';
    case 'bersepeda':
    case 'cycling':
      return 'Cycling';
    case 'berenang':
    case 'swimming':
      return 'Swimming';
    default:
      return raw.trim().isEmpty ? 'Running' : raw.trim();
  }
}

String normalizeAthleteGender(String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'pria':
    case 'male':
      return 'Male';
    case 'wanita':
    case 'female':
      return 'Female';
    case 'non-biner':
    case 'non-binary':
      return 'Non-binary';
    case 'memilih tidak mengatakan':
    case 'prefer not to say':
      return 'Prefer not to say';
    default:
      return raw.trim().isEmpty ? 'Prefer not to say' : raw.trim();
  }
}

String _formatBirthDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final year = date.year.toString();
  return '$day/$month/$year';
}

Timestamp? _parseBirthDateToTimestamp(String raw) {
  final parts = raw.trim().split('/');
  if (parts.length == 3) {
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day != null && month != null && year != null) {
      return Timestamp.fromDate(DateTime(year, month, day));
    }
  }
  final parsedIso = DateTime.tryParse(raw.trim());
  if (parsedIso != null) {
    return Timestamp.fromDate(parsedIso);
  }
  return null;
}

@immutable
class AthleteProfileData {
  final String firstName;
  final String lastName;
  final String city;
  final String country;
  final String primarySport;
  final String bio;
  final String birthDate;
  final String gender;
  final String weightKg;
  final String avatarPath;
  final bool donator;
  final int streak;
  final int weeklyStreak;
  final String? lastStreakDate;

  const AthleteProfileData({
    required this.firstName,
    required this.lastName,
    required this.city,
    required this.country,
    required this.primarySport,
    required this.bio,
    required this.birthDate,
    required this.gender,
    required this.weightKg,
    this.avatarPath = '',
    this.donator = false,
    this.streak = 0,
    this.weeklyStreak = 0,
    this.lastStreakDate,
  });

  String get fullName {
    final trimmedFirst = firstName.trim();
    final trimmedLast = lastName.trim();
    if (trimmedFirst.isEmpty && trimmedLast.isEmpty) {
      return 'Stride Athlete';
    }
    if (trimmedLast.isEmpty) return trimmedFirst;
    if (trimmedFirst.isEmpty) return trimmedLast;
    return '$trimmedFirst $trimmedLast';
  }

  double get parsedWeightKg {
    final normalized = weightKg.replaceAll(',', '.');
    return double.tryParse(normalized) ?? 74.0;
  }

  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime mondayOfWeek(DateTime date) {
    return DateTime(date.year, date.month, date.day - (date.weekday - 1));
  }

  static DateTime? _tryParseIsoDay(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  /// Weekly streak clamped to 0..7; resets if `lastStreakDate` is from a previous week.
  int effectiveWeeklyStreak([DateTime? now]) {
    final lastDay = _tryParseIsoDay(lastStreakDate);
    if (lastDay != null) {
      final monday = mondayOfWeek(now ?? DateTime.now());
      if (lastDay.isBefore(monday)) return 0;
    }
    return weeklyStreak.clamp(0, 7);
  }

  /// Overall streak; resets if `lastStreakDate` is older than yesterday.
  int effectiveStreak([DateTime? now]) {
    final lastDay = _tryParseIsoDay(lastStreakDate);
    if (lastDay != null) {
      final ref = now ?? DateTime.now();
      final yesterday = DateTime(ref.year, ref.month, ref.day - 1);
      if (lastDay.isBefore(yesterday)) return 0;
    }
    return streak < 0 ? 0 : streak;
  }

  /// Returns updated streak state for [activityDate], guarded to at most 1x/day.
  AthleteProfileData withRecordedStreakDay(DateTime activityDate) {
    final targetDay =
        DateTime(activityDate.year, activityDate.month, activityDate.day);
    final targetIso = formatIsoDate(targetDay);
    if (lastStreakDate == targetIso) return this;

    final prevDay = _tryParseIsoDay(lastStreakDate);
    if (prevDay != null && targetDay.isBefore(prevDay)) return this;

    final yesterday =
        DateTime(targetDay.year, targetDay.month, targetDay.day - 1);
    final int nextStreak;
    if (prevDay != null) {
      final isConsecutive = prevDay.year == yesterday.year &&
          prevDay.month == yesterday.month &&
          prevDay.day == yesterday.day;
      nextStreak = isConsecutive ? (streak < 0 ? 0 : streak) + 1 : 1;
    } else {
      nextStreak = (streak < 0 ? 0 : streak) + 1;
    }

    final monday = mondayOfWeek(targetDay);
    final int nextWeeklyStreak;
    if (prevDay != null) {
      nextWeeklyStreak =
          !prevDay.isBefore(monday) ? (weeklyStreak + 1).clamp(1, 7) : 1;
    } else {
      nextWeeklyStreak = (weeklyStreak + 1).clamp(1, 7);
    }

    return copyWith(
      streak: nextStreak,
      weeklyStreak: nextWeeklyStreak,
      lastStreakDate: targetIso,
    );
  }

  AthleteProfileData copyWith({
    String? firstName,
    String? lastName,
    String? city,
    String? country,
    String? primarySport,
    String? bio,
    String? birthDate,
    String? gender,
    String? weightKg,
    String? avatarPath,
    bool? donator,
    int? streak,
    int? weeklyStreak,
    String? lastStreakDate,
    bool clearLastStreakDate = false,
  }) {
    return AthleteProfileData(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      city: city ?? this.city,
      country: country ?? this.country,
      primarySport: primarySport ?? this.primarySport,
      bio: bio ?? this.bio,
      birthDate: birthDate ?? this.birthDate,
      gender: gender ?? this.gender,
      weightKg: weightKg ?? this.weightKg,
      avatarPath: avatarPath ?? this.avatarPath,
      donator: donator ?? this.donator,
      streak: streak ?? this.streak,
      weeklyStreak: weeklyStreak ?? this.weeklyStreak,
      lastStreakDate:
          clearLastStreakDate ? null : (lastStreakDate ?? this.lastStreakDate),
    );
  }

  Map<String, dynamic> toFirestoreMergeMap({String? email}) {
    final String trimmedAvatar = avatarPath.trim();
    final bool isRemoteUrl = trimmedAvatar.toLowerCase().startsWith('http://') ||
        trimmedAvatar.toLowerCase().startsWith('https://');

    return {
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'city': city.trim(),
      'country': country.trim(),
      'primarySport': primarySport,
      'bio': bio.trim(),
      'birthDate': _parseBirthDateToTimestamp(birthDate),
      'gender': gender,
      'weightKg': parsedWeightKg,
      'avatarPath': trimmedAvatar,
      if (isRemoteUrl) 'photoUrl': trimmedAvatar,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toMap() => toFirestoreMergeMap();

  factory AthleteProfileData.fromMap(
    Map<String, dynamic> map, {
    required AthleteProfileData fallback,
  }) {
    final rawBirth = map['birthDate'];
    String parsedBirthDate = fallback.birthDate;
    if (rawBirth is Timestamp) {
      parsedBirthDate = _formatBirthDate(rawBirth.toDate());
    } else if (rawBirth is String && rawBirth.trim().isNotEmpty) {
      parsedBirthDate = rawBirth.trim();
    }

    final rawWeight = map['weightKg'];
    String parsedWeight = fallback.weightKg;
    if (rawWeight is num) {
      parsedWeight = rawWeight.toDouble().toStringAsFixed(1);
    } else if (rawWeight is String && rawWeight.trim().isNotEmpty) {
      parsedWeight = rawWeight.trim();
    }

    final String remoteAvatarPath = (map['avatarPath'] as String? ?? '').trim();
    final String remotePhotoUrl = (map['photoUrl'] as String? ?? '').trim();
    final String resolvedAvatar = remoteAvatarPath.isNotEmpty
      ? remoteAvatarPath
      : (remotePhotoUrl.isNotEmpty ? remotePhotoUrl : fallback.avatarPath);

    final String rawFirst = (map['firstName'] as String? ?? '').trim();
    final String rawLast = (map['lastName'] as String? ?? '').trim();
    final String rawCity = (map['city'] as String? ?? '').trim();
    final String rawCountry = (map['country'] as String? ?? '').trim();
    final String rawBio = (map['bio'] as String? ?? '').trim();

    final bool parsedDonator =
        map['donator'] is bool ? map['donator'] as bool : fallback.donator;
    final int parsedStreak =
        (map['streak'] as num?)?.toInt() ?? fallback.streak;
    final int parsedWeeklyStreak =
        (map['weeklyStreak'] as num?)?.toInt() ?? fallback.weeklyStreak;
    final String? parsedLastStreakDate = map.containsKey('lastStreakDate')
        ? (map['lastStreakDate'] as String?)?.trim()
        : fallback.lastStreakDate;

    return AthleteProfileData(
      firstName: rawFirst.isNotEmpty ? rawFirst : fallback.firstName,
      lastName: map.containsKey('lastName') ? rawLast : fallback.lastName,
      city: rawCity.isNotEmpty ? rawCity : fallback.city,
      country: rawCountry.isNotEmpty ? rawCountry : fallback.country,
      primarySport: normalizeAthleteSport(
        (map['primarySport'] as String?) ?? fallback.primarySport,
      ),
      bio: map.containsKey('bio') ? rawBio : fallback.bio,
      birthDate: parsedBirthDate,
      gender: normalizeAthleteGender(
        (map['gender'] as String?) ?? fallback.gender,
      ),
      weightKg: parsedWeight,
      avatarPath: resolvedAvatar,
      donator: parsedDonator,
      streak: parsedStreak < 0 ? 0 : parsedStreak,
      weeklyStreak: parsedWeeklyStreak.clamp(0, 7),
      lastStreakDate: (parsedLastStreakDate?.isEmpty ?? true)
          ? null
          : parsedLastStreakDate,
    );
  }
}