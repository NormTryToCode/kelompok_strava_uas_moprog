import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/models/friend.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/models/user_profile.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/pages/conversation_page.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/pages/new_chat_page.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/repositories/user_repository.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/widgets/friend_card.dart';
import 'package:kelompok_strava_uas_moprog/shared/providers/follow_provider.dart';

class FriendsPage extends ConsumerStatefulWidget {
  const FriendsPage({super.key});

  @override
  ConsumerState<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends ConsumerState<FriendsPage> {
  Map<String, UserProfile> _profiles = {};
  bool _loading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final users = await UserRepository.instance.getAll();
      if (!mounted) return;
      setState(() {
        _profiles = {for (final u in users) u.uid: u};
        _loading = false;
      });
    } catch (e) {
      debugPrint('Failed to load friends profiles: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  Future<void> _addFriend() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (pageContext) => NewChatPage(
          title: 'Follow Athlete',
          onSelect: (user) {
            final notifier = ref.read(followProvider.notifier);
            if (!notifier.isFollowing(user.uid)) notifier.toggle(user.uid);
            Navigator.pop(pageContext);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final followingIds = ref.watch(followProvider);
    final friends = [
      for (final id in followingIds)
        if (_profiles[id] != null)
          Friend(
            id: id,
            name: _profiles[id]!.name,
            username: _profiles[id]!.username,
          ),
    ];

    return Scaffold(
      backgroundColor: Styles.canvas,
      appBar: AppBar(
        title: const Text('Friends'),
        backgroundColor: Styles.canvas,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Follow athlete',
            icon: const Icon(Icons.person_add),
            onPressed: _addFriend,
          ),
          IconButton(
            tooltip: 'New message',
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NewChatPage()),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _hasError
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Failed to load friends list',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _load,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                )
              : friends.isEmpty
                  ? const Center(
                      child: Text(
                        'Not following anyone yet',
                        style: TextStyle(color: Colors.white70),
                      ),
                    )
                  : ListView.builder(
                      itemCount: friends.length,
                      itemBuilder: (context, i) => FriendCard(
                        friend: friends[i],
                        onRemove: () => ref
                            .read(followProvider.notifier)
                            .toggle(friends[i].id),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ConversationPage(
                              peerUid: friends[i].id,
                              peerName: friends[i].name,
                            ),
                          ),
                        ),
                      ),
                    ),
    );
  }
}