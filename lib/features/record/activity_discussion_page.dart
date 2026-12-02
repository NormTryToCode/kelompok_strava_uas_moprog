import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';

/// Discussion screen for viewing and posting comments on a recorded activity.
class ActivityDiscussionPage extends ConsumerStatefulWidget {
  final String activityId;
  final RecordedActivityModel? fallbackActivity;

  const ActivityDiscussionPage({
    super.key,
    required this.activityId,
    this.fallbackActivity,
  });

  @override
  ConsumerState<ActivityDiscussionPage> createState() =>
      _ActivityDiscussionPageState();
}

class _ActivityDiscussionPageState
    extends ConsumerState<ActivityDiscussionPage> {
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    _commentController.clear();
    await ref
        .read(recordedActivitiesProvider.notifier)
        .addComment(widget.activityId, text);
  }

  @override
  Widget build(BuildContext context) {
    final activities = ref.watch(recordedActivitiesProvider);
    final activity =
        activities.where((e) => e.id == widget.activityId).firstOrNull ??
        widget.fallbackActivity;
    final comments = activity?.comments ?? const <ActivityComment>[];

    return Scaffold(
      backgroundColor: Styles.canvas,
      appBar: AppBar(
        backgroundColor: Styles.canvas,
        foregroundColor: Styles.textPrimary,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Discussion',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: comments.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No comments yet. Start the discussion below!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Styles.textSecondary),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: comments.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final comment = comments[index];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: Styles.cardDecoration(radius: Radii.field),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              comment.author,
                              style: const TextStyle(
                                color: Styles.primaryLight,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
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
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: Styles.surface,
                border: Border(top: BorderSide(color: Styles.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      style: const TextStyle(color: Styles.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Add a comment...',
                        hintStyle: const TextStyle(color: Styles.textMuted),
                        filled: true,
                        fillColor: Styles.fieldFill,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(Radii.field),
                          borderSide: const BorderSide(color: Styles.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(Radii.field),
                          borderSide: const BorderSide(
                            color: Styles.borderGlow,
                          ),
                        ),
                      ),
                      onSubmitted: (_) => _submitComment(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    decoration: Styles.buttonDecoration(radius: Radii.button),
                    child: IconButton(
                      tooltip: 'Send',
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Styles.textPrimary,
                      ),
                      onPressed: _submitComment,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
