import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/models/chat_message.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/models/conversation.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/models/user_profile.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/utils/chat_time.dart';

void main() {
  group('Relationship models & helpers', () {
    test('ChatMessage round-trips JSON and checks sender ownership', () {
      final sentAt = DateTime(2026, 12, 2, 11, 0);
      final msg = ChatMessage.fromJson({
        'id': 'm1',
        'senderUid': 'u1',
        'text': 'Halo',
        'sentAt': sentAt.toIso8601String(),
      });

      expect(msg.id, 'm1');
      expect(msg.isMine('u1'), isTrue);
      expect(msg.isMine('u2'), isFalse);
      expect(msg.toJson(), {
        'senderUid': 'u1',
        'text': 'Halo',
        'sentAt': sentAt.toIso8601String(),
      });
    });

    test('Conversation parses JSON, finds peerUid, and tracks unread state', () {
      final t1 = DateTime(2026, 12, 2, 12, 0);
      final t2 = DateTime(2026, 12, 2, 12, 5);
      final conv = Conversation.fromJson({
        'id': 'u1_u2',
        'participants': ['u1', 'u2'],
        'lastMessage': 'Hai',
        'lastSenderUid': 'u2',
        'updatedAt': t2.toIso8601String(),
        'readAt': {'u1': t1.toIso8601String()},
      });

      expect(conv.chatId, 'u1_u2');
      expect(conv.peerUid('u1'), 'u2');
      expect(conv.isUnread('u1'), isTrue);
      expect(conv.isUnread('u2'), isFalse);
    });

    test('UserProfile.fromJson formats full name and falls back to email handle', () {
      final named = UserProfile.fromJson({
        'id': 'u1',
        'firstName': 'Christoper',
        'lastName': 'Wijaya',
        'email': 'CW@example.com',
      });
      expect(named.name, 'Christoper Wijaya');
      expect(named.username, 'cw');

      final emailOnly = UserProfile.fromJson({
        'id': 'u2',
        'email': 'Runner.One@example.com',
      });
      expect(emailOnly.name, 'runner.one');
      expect(emailOnly.username, 'runner.one');
    });

    test('chat_time formats clock and compares calendar days', () {
      expect(formatClock(DateTime(2026, 12, 2, 7, 5)), '07:05');
      expect(
        isSameDay(DateTime(2026, 12, 2, 9, 0), DateTime(2026, 12, 2, 23, 59)),
        isTrue,
      );
      expect(
        isSameDay(DateTime(2026, 12, 2), DateTime(2026, 12, 3)),
        isFalse,
      );
    });
  });
}
