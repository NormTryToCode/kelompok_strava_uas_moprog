import 'package:kelompok_strava_uas_moprog/features/relationship/utils/chat_time.dart';

class ChatMessage {
  final String id;
  final String senderUid;
  final String text;
  final DateTime sentAt;
  final bool pending;

  const ChatMessage({
    required this.id,
    required this.senderUid,
    required this.text,
    required this.sentAt,
    this.pending = false,
  });

  bool isMine(String myUid) => senderUid == myUid;

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String? ?? '',
        senderUid: json['senderUid'] as String? ?? '',
        text: json['text'] as String? ?? '',
        sentAt: tryParseChatDate(json['sentAt']) ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  Map<String, dynamic> toJson() => {
        'senderUid': senderUid,
        'text': text,
        'sentAt': sentAt.toIso8601String(),
      };
}