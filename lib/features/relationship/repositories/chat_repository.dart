import 'package:firebase_auth/firebase_auth.dart';
import 'package:kelompok_strava_uas_moprog/core/database/database_service.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/models/chat_message.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/models/conversation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRepository {
  static ChatRepository instance = ChatRepository();
  final _db = DatabaseService.instance;

  static String dmChatId(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return ids.join('_');
  }

  Future<void> sendDirectMessage(String peerUid, String text) async {
    final me = FirebaseAuth.instance.currentUser?.uid;
    if (me == null) {
      throw StateError('Sesi login berakhir. Silakan login kembali.');
    }
    final normalizedText = text.trim();

    if (normalizedText.isEmpty) return;

    final chatId = dmChatId(me, peerUid);
    final now = DateTime.now();

    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();

    final messageRef = firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc();

    final message = ChatMessage(
      id: messageRef.id,
      senderUid: me,
      text: normalizedText,
      sentAt: now,
    );

    final conversationRef = firestore
        .collection('chats')
        .doc(chatId);

    batch.set(
      messageRef,
      message.toJson(),
    );

    batch.set(
      conversationRef,
      {
        'participants': [me, peerUid],
        'lastMessage': normalizedText,
        'lastSenderUid': me,
        'updatedAt': now.toIso8601String(),
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  Stream<List<Conversation>> watchConversations() {
    final me = FirebaseAuth.instance.currentUser?.uid;
    if (me == null) return Stream.value(const <Conversation>[]);
    return _db.watchWhereArrayContains('chats', 'participants', me).map((rows) {
      final list = rows.map(Conversation.fromJson).toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    });
  }

  String _path(String chatId) => 'chats/$chatId/messages';
  
  Stream<List<ChatMessage>> watchMessages(String chatId) {
    return FirebaseFirestore.instance
        .collection(_path(chatId))
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      final messages = snap.docs.map((d) {
        final m = ChatMessage.fromJson({...d.data(), 'id': d.id});
        return ChatMessage(
          id: m.id,
          senderUid: m.senderUid,
          text: m.text,
          sentAt: m.sentAt,
          pending: d.metadata.hasPendingWrites,
        );
      }).toList();
      messages.sort((a, b) => a.sentAt.compareTo(b.sentAt));
      return messages;
    });
  }

  Future<void> markRead(String peerUid, {DateTime? minReadAt}) async {
    final me = FirebaseAuth.instance.currentUser?.uid;
    if (me == null) return;
    final now = DateTime.now();
    final readTime =
        minReadAt != null && minReadAt.isAfter(now) ? minReadAt : now;
    await _db.save(
      'chats',
      dmChatId(me, peerUid),
      {
        'readAt': {me: readTime.toIso8601String()},
      },
      merge: true,
    );
  }

  Stream<int> watchUnreadCount() {
    final me = FirebaseAuth.instance.currentUser?.uid;
    if (me == null) return Stream.value(0);
    return watchConversations()
        .map((list) => list.where((c) => c.isUnread(me)).length);
  }
}