import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/repositories/chat_repository.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/widgets/chat_bubble.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/widgets/conversation_tile.dart';

void main() {
  test('dmChatId is deterministic regardless of UID order', () {
    expect(
      ChatRepository.dmChatId('user_b', 'user_a'),
      ChatRepository.dmChatId('user_a', 'user_b'),
    );
    expect(ChatRepository.dmChatId('user_b', 'user_a'), 'user_a_user_b');
  });

  testWidgets('ChatBubble renders message, time, and pending icon when pending', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ChatBubble(
                text: 'Pesan terkirim',
                isMine: true,
                time: '13:00',
                pending: false,
              ),
              ChatBubble(
                text: 'Menunggu koneksi',
                isMine: true,
                time: '13:01',
                pending: true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Pesan terkirim'), findsOneWidget);
    expect(find.text('Menunggu koneksi'), findsOneWidget);
    expect(find.byIcon(Icons.schedule), findsOneWidget);
  });

  testWidgets('ConversationTile displays name, preview, time, and fires onTap', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConversationTile(
            name: 'Christoper',
            preview: 'Ayo lari sore!',
            time: '17:30',
            unread: true,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Christoper'), findsOneWidget);
    expect(find.text('Ayo lari sore!'), findsOneWidget);
    expect(find.text('17:30'), findsOneWidget);

    await tester.tap(find.text('Christoper'));
    expect(tapped, isTrue);
  });
}
