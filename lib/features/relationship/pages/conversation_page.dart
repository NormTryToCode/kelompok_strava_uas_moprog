import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/public_athlete_profile_page.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/models/chat_message.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/repositories/chat_repository.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/widgets/chat_bubble.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/widgets/message_input.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/utils/chat_time.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/widgets/date_separator.dart';

class ConversationPage extends StatefulWidget {
  final String peerUid;
  final String peerName;

  const ConversationPage({
    super.key,
    required this.peerUid,
    required this.peerName,
  });

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  final _repo = ChatRepository.instance;
  late final String? _myUid;
  late final Stream<List<ChatMessage>> _stream;
  String? _markingMessageId;
  String? _lastMarked;

  @override
  void initState() {
    super.initState();
    _myUid = FirebaseAuth.instance.currentUser?.uid;
    _stream = _myUid == null
        ? Stream.value(const <ChatMessage>[])
        : _repo.watchMessages(ChatRepository.dmChatId(_myUid, widget.peerUid));
  }

  Future<void> _markReadSafely(String messageId, DateTime sentAt) async {
    try {
      await _repo.markRead(widget.peerUid, minReadAt: sentAt);

      if (mounted) {
        _lastMarked = messageId;
      }
    } catch (error, stackTrace) {
      debugPrint('Failed to mark conversation as read: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      if (mounted) {
        _markingMessageId = null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = _myUid;
    return Scaffold(
      backgroundColor: Styles.canvas,
      appBar: AppBar(
        title: Text(widget.peerName),
        backgroundColor: Styles.canvas,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            key: const Key('chat_view_profile_button'),
            tooltip: 'View public profile',
            icon: const Icon(Icons.person_outline_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PublicAthleteProfilePage(
                  userId: widget.peerUid,
                  displayName: widget.peerName,
                ),
              ),
            ),
          ),
        ],
      ),
      body: myUid == null
          ? const Center(
              child: Text(
                'Sesi login berakhir. Silakan login kembali.',
                style: TextStyle(color: Colors.white70),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: StreamBuilder<List<ChatMessage>>(
                    stream: _stream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text(
                            'Gagal memuat pesan',
                            style: TextStyle(color: Colors.white70),
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final messages = snapshot.data!;
                      if (messages.isEmpty) {
                        return const Center(
                          child: Text(
                            'Belum ada pesan',
                            style: TextStyle(color: Colors.white70),
                          ),
                        );
                      }
                      final last = messages.last;
                      if (last.senderUid != _myUid &&
                          _lastMarked != last.id &&
                          _markingMessageId != last.id) {
                        _markingMessageId = last.id;

                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          _markReadSafely(last.id, last.sentAt);
                        });
                      }
                      return ListView.builder(
                        reverse: true,
                        itemCount: messages.length,
                        itemBuilder: (context, i) {
                          final index = messages.length - 1 - i;
                          final m = messages[index];
                          final prev = index > 0 ? messages[index - 1] : null;
                          final showDate =
                              prev == null || !isSameDay(prev.sentAt, m.sentAt);
                          return Column(
                            children: [
                              if (showDate)
                                DateSeparator(label: dayLabel(m.sentAt)),
                              ChatBubble(
                                text: m.text,
                                isMine: m.isMine(myUid),
                                time: formatClock(m.sentAt),
                                pending: m.pending,
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
                MessageInput(
                  onSend: (text) =>
                      _repo.sendDirectMessage(widget.peerUid, text),
                ),
              ],
            ),
    );
  }
}
