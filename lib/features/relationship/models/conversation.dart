import 'package:kelompok_strava_uas_moprog/features/relationship/utils/chat_time.dart';

class Conversation {
  final String chatId;
  final List<String> participants;
  final String lastMessage;
  final String lastSenderUid;
  final DateTime updatedAt;
  final Map<String, DateTime> readAt;

  const Conversation({
    required this.chatId,
    required this.participants,
    required this.lastMessage,
    required this.lastSenderUid,
    required this.updatedAt,
    required this.readAt,
  });

  String peerUid(String myUid) =>
      participants.firstWhere((u) => u != myUid, orElse: () => myUid);

  bool isUnread(String myUid) {
    if (lastSenderUid.isEmpty || lastSenderUid == myUid) return false;
    final read = readAt[myUid];
    return read == null || read.isBefore(updatedAt);
  }

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final rawRead = json['readAt'];
    final parsedReadAt = <String, DateTime>{};
    if (rawRead is Map) {
      for (final entry in rawRead.entries) {
        final dt = tryParseChatDate(entry.value);
        if (dt != null) {
          parsedReadAt[entry.key.toString()] = dt;
        }
      }
    }
    final rawParticipants = json['participants'];
    final participants = rawParticipants is List
        ? rawParticipants.whereType<String>().toList()
        : const <String>[];
    return Conversation(
      chatId: json['id'] as String? ?? '',
      participants: participants,
      lastMessage: json['lastMessage'] as String? ?? '',
      lastSenderUid: json['lastSenderUid'] as String? ?? '',
      updatedAt:
          tryParseChatDate(json['updatedAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      readAt: parsedReadAt,
    );
  }
}
