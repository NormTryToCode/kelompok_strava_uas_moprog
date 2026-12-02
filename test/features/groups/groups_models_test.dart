import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/channel_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/club_creation_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/club_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/utils/event_date_format.dart';

void main() {
  group('Club model', () {
    test('fromCreation initializes basic fields and privacy correctly', () {
      final draft = ClubCreationModel(
        name: 'Jakarta Night Runners',
        description: 'Easy 5K every Thursday night',
        sport: ClubSport.allSports,
        types: [ClubType.option.first],
        privacy: ClubPrivacy.private,
        isGlobal: true,
        avatarPath: 'data:image/jpeg;base64,/9j/4AAQ',
      );

      final club = Club.fromCreation(draft);

      expect(club.name, 'Jakarta Night Runners');
      expect(club.description, 'Easy 5K every Thursday night');
      expect(club.isPrivate, isTrue);
      expect(club.isGlobal, isTrue);
      expect(club.avatarPath, startsWith('data:image/jpeg;base64,'));
    });

    test('copyWith updates pending requests and clears cover when requested', () {
      final draft = ClubCreationModel(
        name: 'Stride Cyclists',
        sport: ClubSport.allSports,
        types: [ClubType.option.first],
        privacy: ClubPrivacy.private,
        isGlobal: true,
      );

      final base = Club.fromCreation(draft).copyWith(
        coverPath: 'data:image/jpeg;base64,/9j/cover',
        pendingRequestIds: const ['u1', 'u2'],
      );

      final updated = base.copyWith(
        clearCover: true,
        pendingRequestIds: const [],
      );

      expect(base.coverPath, isNotNull);
      expect(base.pendingRequestIds.length, 2);
      expect(updated.coverPath, isNull);
      expect(updated.pendingRequestIds, isEmpty);
    });

    test('toJson and fromJson preserve avatarPath and coverPath', () {
      final draft = ClubCreationModel(
        name: 'Bandung Trail Club',
        sport: ClubSport.allSports,
        types: [ClubType.option.first],
        privacy: ClubPrivacy.public,
        isGlobal: true,
        avatarPath: 'data:image/jpeg;base64,/9j/avatar',
      );

      final original = Club.fromCreation(draft).copyWith(
        coverPath: 'data:image/jpeg;base64,/9j/cover',
      );

      final restored = Club.fromJson(original.toJson());

      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.avatarPath, original.avatarPath);
      expect(restored.coverPath, original.coverPath);
    });
  });

  group('ChannelPostPermission', () {
    test('has distinct everyone and adminsOnly options', () {
      expect(
        ChannelPostPermission.everyone,
        isNot(equals(ChannelPostPermission.adminsOnly)),
      );
    });
  });

  group('event_date_format utils', () {
    test('formatClock24 pads single-digit hour and minute', () {
      expect(formatClock24(DateTime(2026, 12, 2, 6, 5)), '06:05');
      expect(formatClock24(DateTime(2026, 12, 2, 18, 45)), '18:45');
    });

    test('weekdayShort and monthShort return expected abbreviations', () {
      expect(weekdayShort(DateTime.monday), isNotEmpty);
      expect(monthShort(12), 'Dec');
    });
  });
}