import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/database/storage_user_id.dart';
import 'package:kelompok_strava_uas_moprog/core/extensions/date_time_extensions.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/create_feed_post_page.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/feed_posts_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/models/feed_post.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_review_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/public_athlete_profile_page.dart';
import 'package:kelompok_strava_uas_moprog/shared/providers/follow_provider.dart';

const List<String> _feedFilterTags = [
  'All',
  'Running',
  'Cycling',
  'Trail',
  'Workout',
  'Milestone',
];

class HomePostsSection extends ConsumerStatefulWidget {
  const HomePostsSection({super.key});

  @override
  ConsumerState<HomePostsSection> createState() => _HomePostsSectionState();
}

class _HomePostsSectionState extends ConsumerState<HomePostsSection> {
  String _selectedTag = 'All';
  bool _refreshing = false;

  void _openCreatePost(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CreateFeedPostPage()));
  }

  void _openEditPost(BuildContext context, FeedPost post) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CreateFeedPostPage(existing: post),
      ),
    );
  }

  Future<void> _refreshPosts() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    await ref.read(feedPostsProvider.notifier).load();
    if (!mounted) return;
    setState(() => _refreshing = false);
  }

  void _openComments(BuildContext context, FeedPost post) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Styles.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CommentsSheet(post: post),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    FeedPost post,
    String currentUid,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Styles.surface,
        title: const Text(
          'Delete Post?',
          style: TextStyle(
            color: Styles.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'Remove "${post.title}" from the community feed?',
          style: const TextStyle(color: Styles.textSecondary),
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
              'Delete',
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
      await ref
          .read(feedPostsProvider.notifier)
          .remove(post.id, requesterId: currentUid);
    }
  }

  Future<void> _openRecordedActivity(
    BuildContext context,
    FeedPost post,
    String currentUid,
  ) async {
    final activityId = post.id.substring(4);
    final activity = await ref
        .read(recordedActivitiesProvider.notifier)
        .fetchById(activityId);
    if (!context.mounted) return;
    if (activity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Activity details unavailable.')),
      );
      return;
    }
    final isFollowing =
        activity.userId.isNotEmpty &&
        ref.read(followProvider).contains(activity.userId);
    if (!activity.isVisibleTo(
      viewerUid: currentUid,
      isFollowingOwner: isFollowing,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This activity is private.')),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ActivityReviewPage(
          activityId: activity.id,
          initialActivity: activity,
          readOnly: activity.userId.isNotEmpty && activity.userId != currentUid,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final posts = ref.watch(feedPostsProvider);
    final currentUid = resolveStorageUserId();
    final visiblePosts = _selectedTag == 'All'
        ? posts
        : posts.where((p) => p.tag == _selectedTag).toList(growable: false);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Community Feed',
                  style: TextStyle(
                    color: Styles.textPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh feed',
                onPressed: _refreshing ? null : _refreshPosts,
                icon: _refreshing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Styles.primaryLight,
                        ),
                      )
                    : const Icon(
                        Icons.refresh_rounded,
                        size: 20,
                        color: Styles.textSecondary,
                      ),
              ),
              TextButton.icon(
                onPressed: () => _openCreatePost(context),
                icon: const Icon(
                  Icons.add_circle_outline,
                  size: 18,
                  color: Styles.primaryLight,
                ),
                label: const Text(
                  'New Post',
                  style: TextStyle(
                    color: Styles.primaryLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (posts.isNotEmpty) ...[
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final tag in _feedFilterTags)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(tag),
                        selected: _selectedTag == tag,
                        selectedColor: Styles.primary,
                        backgroundColor: Styles.surface,
                        labelStyle: TextStyle(
                          color: _selectedTag == tag
                              ? Styles.textPrimary
                              : Styles.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _selectedTag = tag),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (posts.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Styles.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Styles.border),
              ),
              child: Column(
                children: [
                  const Text(
                    'No posts yet',
                    style: TextStyle(
                      color: Styles.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Share your workout story or photo with the Stride community.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Styles.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () => _openCreatePost(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: Styles.primary,
                      foregroundColor: Styles.textPrimary,
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Create Post'),
                  ),
                ],
              ),
            )
          else if (visiblePosts.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Styles.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Styles.border),
              ),
              child: Column(
                children: [
                  Text(
                    'No $_selectedTag posts yet',
                    style: const TextStyle(
                      color: Styles.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => setState(() => _selectedTag = 'All'),
                    child: const Text(
                      'Show all posts',
                      style: TextStyle(color: Styles.primaryLight),
                    ),
                  ),
                ],
              ),
            )
          else
            for (final post in visiblePosts)
              _FeedPostCard(
                post: post,
                isLiked: post.isLikedBy(currentUid),
                isOwner:
                    post.authorId.isNotEmpty && post.authorId == currentUid,
                onLike: () => ref
                    .read(feedPostsProvider.notifier)
                    .toggleLike(post.id, userId: currentUid),
                onComment: () => _openComments(context, post),
                onEdit: () => _openEditPost(context, post),
                onDelete: () => _confirmDelete(context, post, currentUid),
                onOpenAuthor:
                    post.authorId.isNotEmpty && post.authorId != currentUid
                    ? () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PublicAthleteProfilePage(
                            userId: post.authorId,
                            displayName: post.authorName,
                            photoUrl: post.authorPhotoUrl,
                          ),
                        ),
                      )
                    : null,
                onViewActivity: post.id.startsWith('rec_')
                    ? () => _openRecordedActivity(context, post, currentUid)
                    : null,
              ),
        ],
      ),
    );
  }
}

class _CommentsSheet extends ConsumerStatefulWidget {
  final FeedPost post;

  const _CommentsSheet({required this.post});

  @override
  ConsumerState<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<_CommentsSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _resolveCommentAuthor() {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final name = user?.displayName?.trim();
      if (name != null && name.isNotEmpty) return name;
      final emailPrefix = user?.email?.split('@').first.trim();
      if (emailPrefix != null && emailPrefix.isNotEmpty) return emailPrefix;
    } catch (_) {}
    return 'Stride Athlete';
  }

  void _submit(String postId) {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    ref
        .read(feedPostsProvider.notifier)
        .addComment(
          postId,
          FeedComment(
            id: 'c_${DateTime.now().microsecondsSinceEpoch}',
            authorName: _resolveCommentAuthor(),
            text: text,
            createdAt: DateTime.now(),
          ),
        );
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final latest = ref
        .watch(feedPostsProvider)
        .firstWhere((p) => p.id == widget.post.id, orElse: () => widget.post);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Comments (${latest.comments.length})',
            style: const TextStyle(
              color: Styles.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (latest.comments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No comments yet. Be the first to cheer!',
                style: TextStyle(color: Styles.textSecondary),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: latest.comments.length,
                itemBuilder: (_, i) {
                  final comment = latest.comments[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${comment.authorName} • ${comment.createdAt.timeAgo()}',
                          style: const TextStyle(
                            color: Styles.primaryLight,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          comment.text,
                          style: const TextStyle(
                            color: Styles.textPrimary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _submit(latest.id),
                  style: const TextStyle(color: Styles.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Write a comment...',
                    hintStyle: const TextStyle(color: Styles.textMuted),
                    filled: true,
                    fillColor: Styles.fieldFill,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Styles.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Styles.primary,
                  foregroundColor: Styles.textPrimary,
                ),
                icon: const Icon(Icons.send_rounded, size: 18),
                onPressed: () => _submit(latest.id),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeedPostCard extends StatelessWidget {
  final FeedPost post;
  final bool isLiked;
  final bool isOwner;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onOpenAuthor;
  final VoidCallback? onViewActivity;

  const _FeedPostCard({
    required this.post,
    required this.isLiked,
    required this.isOwner,
    required this.onLike,
    required this.onComment,
    required this.onEdit,
    required this.onDelete,
    this.onOpenAuthor,
    this.onViewActivity,
  });

  Widget _buildAuthorAvatar() {
    final photo = post.authorPhotoUrl?.trim();
    if (photo != null &&
        (photo.startsWith('http://') || photo.startsWith('https://'))) {
      return ClipOval(
        child: Image.network(
          photo,
          width: 38,
          height: 38,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _initials(),
        ),
      );
    }
    return _initials();
  }

  Widget _initials() {
    return CircleAvatar(
      radius: 19,
      backgroundColor: Styles.surfaceHighlight,
      foregroundColor: Styles.primaryLight,
      child: Text(
        post.authorName.isEmpty ? 'S' : post.authorName[0].toUpperCase(),
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imagePath = post.imagePath;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Styles.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Styles.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onOpenAuthor,
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      _buildAuthorAvatar(),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              post.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Styles.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              post.createdAt.timeAgo(),
                              style: const TextStyle(
                                color: Styles.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Styles.surfaceHighlight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  post.tag,
                  style: const TextStyle(
                    color: Styles.primaryLight,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isOwner) ...[
                IconButton(
                  tooltip: 'Edit ${post.title}',
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: Styles.textMuted,
                    size: 19,
                  ),
                  onPressed: onEdit,
                ),
                IconButton(
                  tooltip: 'Delete ${post.title}',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Styles.textMuted,
                    size: 20,
                  ),
                  onPressed: onDelete,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(
            post.title,
            style: const TextStyle(
              color: Styles.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            post.caption,
            style: const TextStyle(
              color: Styles.textSecondary,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          if (imagePath != null && imagePath.isNotEmpty) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(
                File(imagePath),
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(color: Styles.divider, height: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              InkWell(
                onTap: onLike,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isLiked ? Icons.favorite : Icons.favorite_border,
                        size: 18,
                        color: isLiked ? Styles.danger : Styles.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${post.likes} likes',
                        style: const TextStyle(
                          color: Styles.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              InkWell(
                onTap: onComment,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline,
                        size: 17,
                        color: Styles.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${post.comments.length} comments',
                        style: const TextStyle(
                          color: Styles.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (onViewActivity != null) ...[
                const Spacer(),
                InkWell(
                  key: Key('view_post_activity_${post.id}'),
                  onTap: onViewActivity,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.route_outlined,
                          size: 16,
                          color: Styles.primaryLight,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'View Activity',
                          style: TextStyle(
                            color: Styles.primaryLight,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
