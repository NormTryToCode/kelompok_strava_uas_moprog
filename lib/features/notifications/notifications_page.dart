import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/extensions/date_time_extensions.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/club_invite_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/club_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/invite_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/notifications/notification_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/notifications/widgets/notification_tile.dart';
import 'package:kelompok_strava_uas_moprog/shared/widgets/app_header.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  ScaffoldMessengerState? _messenger;
  Timer? _snackBarTimer;

  @override
  void initState() {
    super.initState();
    Future.microtask(_refreshAll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
  }

  @override
  void dispose() {
    _snackBarTimer?.cancel();
    _messenger?.hideCurrentSnackBar();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    if (!mounted) return;
    await ref.read(notificationsProvider.notifier).load();
    try {
      if (FirebaseAuth.instance.currentUser != null) {
        ref.invalidate(myPendingInvitesProvider);
        await ref.read(myPendingInvitesProvider.future);
      }
    } catch (_) {}
  }

  Future<void> _acceptInvite(ClubInvite invite) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      try {
        await ref.read(clubsProvider.future);
      } catch (_) {}
      await ref.read(myPendingInvitesProvider.notifier).accept(invite);
      final clubLabel =
          invite.clubName.isNotEmpty ? invite.clubName : 'the club';
      ref
          .read(notificationsProvider.notifier)
          .notifyClubJoined(clubName: clubLabel);
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            content: Text('Joined $clubLabel'),
          ),
        );
    } catch (e) {
      debugPrint('Accept club invite error: $e');
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            content: Text('Failed to accept: $e'),
          ),
        );
    }
  }

  Future<void> _declineInvite(ClubInvite invite) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(myPendingInvitesProvider.notifier).decline(invite);
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            content: Text('Club invitation declined'),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            content: Text('Failed to decline club invite.'),
          ),
        );
    }
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Styles.surface,
        title: const Text(
          'Clear all notifications?',
          style: TextStyle(
            color: Styles.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          'This removes all activity and social notifications from your list.',
          style: TextStyle(color: Styles.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Styles.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Clear',
              style: TextStyle(
                color: Styles.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(notificationsProvider.notifier).clearAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(notificationsProvider);
    final pendingInvites = ref.watch(pendingClubInvitesProvider);
    final unreadNotifications = list.where((item) => !item.isRead).length;
    final notifier = ref.read(notificationsProvider.notifier);

    return Scaffold(
      backgroundColor: Styles.canvas,
      appBar: AppHeader(
        title: 'Notifications',
        showBackButton: true,
        actions: [
          if (unreadNotifications > 0)
            TextButton(
              onPressed: notifier.markAllAsRead,
              child: const Text('Mark all read'),
            ),
          if (list.isNotEmpty)
            IconButton(
              tooltip: 'Clear all notifications',
              icon: const Icon(
                Icons.delete_sweep_outlined,
                color: Styles.textSecondary,
              ),
              onPressed: _confirmClearAll,
            ),
        ],
      ),
      body: RefreshIndicator(
        color: Styles.primary,
        backgroundColor: Styles.surface,
        onRefresh: _refreshAll,
        child: list.isEmpty && pendingInvites.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 180),
                  Center(
                    child: Text(
                      'No notifications yet',
                      style:
                          TextStyle(color: Styles.textSecondary, fontSize: 18),
                    ),
                  ),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (pendingInvites.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text(
                        'CLUB INVITATIONS',
                        style: TextStyle(
                          color: Styles.primaryLight,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    for (final invite in pendingInvites)
                      _ClubInviteCard(
                        invite: invite,
                        onAccept: () => _acceptInvite(invite),
                        onDecline: () => _declineInvite(invite),
                      ),
                  ],
                  for (var i = 0; i < list.length; i++)
                    Dismissible(
                      key: ValueKey(list[i].id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        color: Styles.danger,
                        child: const Icon(
                          Icons.delete_outline,
                          color: Styles.textPrimary,
                        ),
                      ),
                      onDismissed: (_) {
                        final removed = list[i];
                        final index = i;
                        notifier.remove(removed.id);
                        _snackBarTimer?.cancel();
                        final messenger = ScaffoldMessenger.of(context);
                        messenger.hideCurrentSnackBar();
                        final controller = messenger.showSnackBar(
                          SnackBar(
                            duration: const Duration(seconds: 3),
                            behavior: SnackBarBehavior.floating,
                            showCloseIcon: true,
                            content: const Text('Notification removed'),
                            action: SnackBarAction(
                              label: 'Undo',
                              onPressed: () {
                                _snackBarTimer?.cancel();
                                notifier.restore(removed, index);
                              },
                            ),
                          ),
                        );
                        _snackBarTimer = Timer(
                          const Duration(seconds: 3),
                          () => controller.close(),
                        );
                      },
                      child: NotificationTile(
                        item: list[i],
                        onTap: () => notifier.markAsRead(list[i].id),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _ClubInviteCard extends StatelessWidget {
  final ClubInvite invite;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _ClubInviteCard({
    required this.invite,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final clubName =
        invite.clubName.isNotEmpty ? invite.clubName : 'a Stride club';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Styles.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Styles.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${invite.invitedByName} invited you to join $clubName',
            style: const TextStyle(
              color: Styles.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            invite.invitedAt.timeAgo(),
            style: const TextStyle(color: Styles.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onAccept,
                  style: FilledButton.styleFrom(
                    backgroundColor: Styles.primary,
                    foregroundColor: Styles.textPrimary,
                  ),
                  child: const Text('Accept'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: onDecline,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Styles.textSecondary,
                    side: const BorderSide(color: Styles.borderStrong),
                  ),
                  child: const Text('Decline'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}