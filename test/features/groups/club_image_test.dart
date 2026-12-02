import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/widgets/club_image.dart';

const _validBase64Png =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

void main() {
  group('encodeClubImage', () {
    test('returns data URI when file size is within maxBytes', () async {
      final bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);
      final file = XFile.fromData(bytes, name: 'avatar.jpg');

      final result = await encodeClubImage(file, maxBytes: 1024);

      expect(result, isNotNull);
      expect(result, startsWith('data:image/jpeg;base64,'));
    });

    test('returns null when file exceeds maxBytes', () async {
      final oversized = Uint8List(500);
      final file = XFile.fromData(oversized, name: 'large.jpg');

      final result = await encodeClubImage(file, maxBytes: 100);

      expect(result, isNull);
    });

    test('returns null when file is empty', () async {
      final file = XFile.fromData(Uint8List(0), name: 'empty.jpg');

      final result = await encodeClubImage(file);

      expect(result, isNull);
    });
  });

  group('ClubImage widget', () {
    testWidgets('renders fallback when path is null or empty', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ClubImage(
              path: null,
              fallback: Text('FALLBACK_INITIALS'),
            ),
          ),
        ),
      );

      expect(find.text('FALLBACK_INITIALS'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('renders Image.memory when given valid Base64 data URI', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ClubImage(
              path: _validBase64Png,
              width: 48,
              height: 48,
              fallback: Text('FALLBACK_INITIALS'),
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('FALLBACK_INITIALS'), findsNothing);
    });

    testWidgets('renders fallback when Base64 payload is malformed', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ClubImage(
              path: 'data:image/jpeg;base64,%%%INVALID%%%',
              fallback: Text('FALLBACK_INITIALS'),
            ),
          ),
        ),
      );

      expect(find.text('FALLBACK_INITIALS'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
  });
}