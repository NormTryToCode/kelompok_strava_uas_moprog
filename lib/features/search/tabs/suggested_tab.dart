import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/notifications/notification_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/relationship/pages/conversation_page.dart';
import 'package:kelompok_strava_uas_moprog/features/search/models/person.dart';
import 'package:kelompok_strava_uas_moprog/features/search/search_people_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/search/widgets/follow_button.dart';
import 'package:kelompok_strava_uas_moprog/features/search/widgets/person_tile.dart';
import 'package:kelompok_strava_uas_moprog/shared/providers/follow_provider.dart';

class SuggestedTab extends ConsumerWidget {
  final List<Person>? people;

  const SuggestedTab({super.key, this.people});

  void _openChat(BuildContext context, Person person) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConversationPage(
          peerUid: person.id,
          peerName: person.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final following = ref.watch(followProvider);
    final watchedPeople = ref.watch(searchPeopleProvider);
    final list = people ?? watchedPeople;

    return Column(
      children: [
        const _SectionLabel('PEOPLE YOU MAY KNOW'),
        Expanded(
          child: list.isEmpty
              ? const Center(
                  child: Text(
                    'No athletes found yet',
                    style: TextStyle(color: Styles.textSecondary, fontSize: 15),
                  ),
                )
              : ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final person = list[i];
                    final isFollowing = following.contains(person.id);
                    return PersonTile(
                      person: person,
                      onTap: () => _openChat(context, person),
                      trailing: FollowButton(
                        isFollowing: isFollowing,
                        onPressed: () {
                          ref.read(followProvider.notifier).toggle(person.id);
                          if (!isFollowing) {
                            ref
                                .read(notificationsProvider.notifier)
                                .notifyFollowing(personName: person.name);
                          }
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Styles.surface,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        text,
        style: const TextStyle(
          color: Styles.primaryLight,
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}