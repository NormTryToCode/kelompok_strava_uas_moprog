import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/activity_analysis_charts.dart';
import 'package:share_plus/share_plus.dart';

/// Share template selector with Copy link, Save, Sticker Copy, and 3-column Share via sheet.
class ActivitySharePage extends StatefulWidget {
  final RecordedActivityModel activity;

  const ActivitySharePage({
    super.key,
    required this.activity,
  });

  @override
  State<ActivitySharePage> createState() => _ActivitySharePageState();
}

class _ActivitySharePageState extends State<ActivitySharePage> {
  final PageController _pageController = PageController(viewportFraction: 0.88);
  int _selectedTemplate = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String get _shareSummaryText {
    final a = widget.activity;
    if (a.isStrengthActivity) {
      final muscles = a.trainedMuscles.isEmpty
          ? 'Full Body'
          : a.trainedMuscles.join(', ');
      return 'STRIDE • ${a.effectiveTitle}\n'
          'Avg HR: ${a.avgHeartRateBpm > 0 ? '${a.avgHeartRateBpm} bpm' : '-- bpm'}\n'
          'Max HR: ${a.maxHeartRateBpm > 0 ? '${a.maxHeartRateBpm} bpm' : '-- bpm'}\n'
          'Muscles: $muscles\n'
          'Calories: ${a.calories} kcal\n'
          'Time: ${formatDurationClock(a.movingTime)}';
    }
    return 'STRIDE • ${a.effectiveTitle}\n'
        'Distance: ${a.distanceKm.toStringAsFixed(2)} km\n'
        'Time moved: ${a.movingTime.inSeconds}s\n'
        'Elv gain: ${a.elevationGainM.round()} m\n'
        'Time: ${formatDurationClock(a.elapsedTime)}';
  }

  Future<void> _copyToClipboard(String text, String feedback) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _showMessage(feedback);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Styles.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.chip),
            side: const BorderSide(color: Styles.borderGlow),
          ),
          content: Text(
            message,
            style: const TextStyle(color: Styles.textPrimary),
          ),
        ),
      );
  }

  void _showShareViaSheet() {
    const channels = <_ShareChannel>[
      _ShareChannel('Link', Icons.link_rounded),
      _ShareChannel('Instagram\nMessages', Icons.send_rounded),
      _ShareChannel('Instagram\nFeed', Icons.grid_on_rounded),
      _ShareChannel('Instagram\nStories', Icons.auto_awesome_rounded),
      _ShareChannel('Instagram\nReels', Icons.movie_creation_outlined),
      _ShareChannel('Instagram\nEdits', Icons.tune_rounded),
      _ShareChannel('X\nChat', Icons.chat_bubble_outline_rounded),
      _ShareChannel('X\nPost', Icons.alternate_email_rounded),
      _ShareChannel('Gmail', Icons.mail_outline_rounded),
      _ShareChannel('Gmail\nChat', Icons.forum_outlined),
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.45,
          maxChildSize: 0.90,
          expand: false,
          builder: (sheetContext, scrollController) {
            return Material(
              color: Styles.surface,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(Radii.card),
                ),
                side: BorderSide(color: Styles.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 10),
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Styles.borderStrong,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 14, 20, 12),
                      child: Text(
                        'Share via',
                        style: TextStyle(
                          color: Styles.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Expanded(
                      child: GridView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.95,
                            ),
                        itemCount: channels.length,
                        itemBuilder: (context, index) {
                          final channel = channels[index];
                          return InkWell(
                            borderRadius: BorderRadius.circular(Radii.field),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              if (channel.label == 'Link') {
                                _copyToClipboard(
                                  'https://stride.app/activities/${widget.activity.id}',
                                  'Activity link copied.',
                                );
                              } else {
                                SharePlus.instance.share(
                                  ShareParams(text: _shareSummaryText),
                                );
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: Styles.cardDecoration(
                                radius: Radii.field,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: Styles.surfaceHighlight,
                                    child: Icon(
                                      channel.icon,
                                      color: Styles.primaryLight,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    channel.label,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Styles.textPrimary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final templateNames = [
      'Neon Glow',
      'Sticker Minimal',
      widget.activity.isStrengthActivity ? 'Strength Card' : 'Route Banner',
      'Obsidian Card',
    ];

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
          'Share Activity',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: templateNames.length,
              onPageChanged: (index) =>
                  setState(() => _selectedTemplate = index),
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 12,
                  ),
                  child: _ShareTemplateCard(
                    activity: widget.activity,
                    variantIndex: index,
                    variantName: templateNames[index],
                  ),
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < templateNames.length; i++)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _selectedTemplate == i ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _selectedTemplate == i
                        ? Styles.primaryLight
                        : Styles.borderStrong,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              decoration: const BoxDecoration(
                color: Styles.surface,
                border: Border(top: BorderSide(color: Styles.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ShareBottomButton(
                      icon: Icons.link_rounded,
                      label: 'Copy link',
                      onTap: () => _copyToClipboard(
                        'https://stride.app/activities/${widget.activity.id}',
                        'Activity link copied.',
                      ),
                    ),
                  ),
                  Expanded(
                    child: _ShareBottomButton(
                      icon: Icons.download_rounded,
                      label: 'Save',
                      onTap: () => _showMessage(
                        'Saved "${templateNames[_selectedTemplate]}" template.',
                      ),
                    ),
                  ),
                  Expanded(
                    child: _ShareBottomButton(
                      icon: Icons.copy_all_rounded,
                      label: 'Copy sticker',
                      onTap: () => _copyToClipboard(
                        _shareSummaryText,
                        'Sticker summary copied to clipboard.',
                      ),
                    ),
                  ),
                  Expanded(
                    child: _ShareBottomButton(
                      icon: Icons.share_rounded,
                      label: 'More',
                      onTap: _showShareViaSheet,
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

class _ShareTemplateCard extends StatelessWidget {
  final RecordedActivityModel activity;
  final int variantIndex;
  final String variantName;

  const _ShareTemplateCard({
    required this.activity,
    required this.variantIndex,
    required this.variantName,
  });

  @override
  Widget build(BuildContext context) {
    final gradient = switch (variantIndex) {
      0 => Styles.surfaceGradient(
        start: Styles.surface,
        end: Styles.surfaceHighlight,
      ),
      1 => Styles.linearGradient(
        colors: const [Styles.fieldFill, Styles.surfaceElevated],
      ),
      2 => Styles.linearGradient(
        colors: const [Styles.primaryDark, Styles.surface],
      ),
      _ => Styles.surfaceGradient(
        start: Styles.canvas,
        end: Styles.surfaceElevated,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(
          color: variantIndex == 0 ? Styles.borderGlow : Styles.borderStrong,
        ),
        boxShadow: Styles.ambientGlow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'STRIDE',
                style: TextStyle(
                  color: Styles.primaryLight,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.0,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Styles.canvas.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(Radii.chip),
                  border: Border.all(color: Styles.borderStrong),
                ),
                child: Text(
                  variantName,
                  style: const TextStyle(
                    color: Styles.secondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            activity.effectiveTitle,
            style: const TextStyle(
              color: Styles.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          if (activity.isStrengthActivity) ...[
            Row(
              children: [
                Expanded(
                  child: _TemplateStat(
                    label: 'Avg HR',
                    value: activity.avgHeartRateBpm > 0
                        ? '${activity.avgHeartRateBpm} bpm'
                        : '-- bpm',
                  ),
                ),
                Expanded(
                  child: _TemplateStat(
                    label: 'Max HR',
                    value: activity.maxHeartRateBpm > 0
                        ? '${activity.maxHeartRateBpm} bpm'
                        : '-- bpm',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _TemplateStat(
                    label: 'Calories',
                    value: '${activity.calories} kcal',
                  ),
                ),
                Expanded(
                  child: _TemplateStat(
                    label: 'Time',
                    value: formatDurationClock(activity.movingTime),
                  ),
                ),
              ],
            ),
            if (activity.trainedMuscles.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final muscle in activity.trainedMuscles.take(4))
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Styles.surfaceHighlight,
                        borderRadius: BorderRadius.circular(Radii.chip),
                        border: Border.all(color: Styles.borderStrong),
                      ),
                      child: Text(
                        muscle,
                        style: const TextStyle(
                          color: Styles.secondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (activity.trainedMuscles.length > 4)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Styles.surfaceElevated,
                        borderRadius: BorderRadius.circular(Radii.chip),
                        border: Border.all(color: Styles.border),
                      ),
                      child: Text(
                        '+${activity.trainedMuscles.length - 4}',
                        style: const TextStyle(
                          color: Styles.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: _TemplateStat(
                    label: 'Distance',
                    value: '${activity.distanceKm.toStringAsFixed(2)} km',
                  ),
                ),
                Expanded(
                  child: _TemplateStat(
                    label: 'Time moved',
                    value: '${activity.movingTime.inSeconds} s',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _TemplateStat(
                    label: 'Elv gain',
                    value: '${activity.elevationGainM.round()} m',
                  ),
                ),
                Expanded(
                  child: _TemplateStat(
                    label: 'Time',
                    value: formatDurationClock(activity.elapsedTime),
                  ),
                ),
              ],
            ),
          ],
          const Spacer(),
        ],
      ),
    );
  }
}

class _TemplateStat extends StatelessWidget {
  final String label;
  final String value;
  const _TemplateStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Styles.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Styles.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _ShareBottomButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ShareBottomButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.chip),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Styles.primaryLight, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Styles.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareChannel {
  final String label;
  final IconData icon;
  const _ShareChannel(this.label, this.icon);
}
