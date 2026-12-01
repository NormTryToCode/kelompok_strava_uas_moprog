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
    );
  }
}