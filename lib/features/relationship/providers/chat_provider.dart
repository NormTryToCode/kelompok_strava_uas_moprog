import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_providers.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/repositories/chat_repository.dart';

final unreadDmCountProvider = StreamProvider.autoDispose<int>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(0);
  return ChatRepository.instance.watchUnreadCount();
});
