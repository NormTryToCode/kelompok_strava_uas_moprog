import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_template.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/activity_share_link_service.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/activity_share_service.dart';
import 'package:kelompok_strava_uas_moprog/features/record/shared_activity_preview_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/activity_share_template_card.dart';

/// Share template selector with real PNG export, image clipboard copy, gallery save, and social sharing.
class ActivitySharePage extends StatefulWidget {
  final RecordedActivityModel activity;
  final ActivityShareService? shareService;
  final ActivityShareLinkService? shareLinkService;

  const ActivitySharePage({
    super.key,
    required this.activity,
    this.shareService,
    this.shareLinkService,
  });

  @override
  State<ActivitySharePage> createState() => _ActivitySharePageState();
}

class _ActivitySharePageState extends State<ActivitySharePage> {
  final PageController _pageController = PageController(viewportFraction: 0.88);
  late final ActivityShareService _shareService =
      widget.shareService ?? ActivityShareService();
  late final ActivityShareLinkService _shareLinkService =
      widget.shareLinkService ?? const ActivityShareLinkService();
  late final List<GlobalKey> _templateKeys = List.generate(
    ActivityShareTemplateType.values.length,
    (_) => GlobalKey(),
  );

  int _selectedTemplate = 0;
  ActivityShareOptions _options = const ActivityShareOptions();
  bool _isExporting = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  ActivityShareTemplateType get _currentTemplateType =>
      ActivityShareTemplateType.values[_selectedTemplate];

  String get _currentTemplateLabel =>
      _currentTemplateType.labelFor(widget.activity.isStrengthActivity);

  String get _shareSummaryText =>
      ActivityShareFormatter.buildCaption(widget.activity);

  Future<Uint8List?> _captureCurrentTemplatePng() async {
    if (_isExporting) return null;
    setState(() => _isExporting = true);
    try {
      return await _shareService.captureTemplatePng(
        _templateKeys[_selectedTemplate],
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _copyLink() async {
    final result = await _shareLinkService.createShareableLink(
      widget.activity,
      templateType: _currentTemplateType,
    );
    await Clipboard.setData(ClipboardData(text: result.shareUrl));
    if (!mounted) return;
    _showMessage(
      result.syncedToCloud
          ? 'Activity link copied & synced.'
          : 'Activity link copied.',
    );
  }

  Future<void> _openShareLinkPreview() async {
    final result = await _shareLinkService.createShareableLink(
      widget.activity,
      templateType: _currentTemplateType,
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SharedActivityPreviewPage(
          activity: widget.activity,
          initialTemplateType: _currentTemplateType,
          initialShareUrl: result.shareUrl,
          shareOptions: _options,
        ),
      ),
    );
  }

  Future<void> _saveTemplateToGallery() async {
    final pngBytes = await _captureCurrentTemplatePng();
    if (!mounted) return;
    if (pngBytes == null) {
      _showMessage('Unable to render template image. Please try again.');
      return;
    }

    final savedPath = await _shareService.saveTemplateToGallery(
      pngBytes: pngBytes,
      activityId: widget.activity.id,
      variantSlug: _currentTemplateType.slug,
    );
    if (!mounted) return;

    if (savedPath != null) {
      _showMessage('Saved "$_currentTemplateLabel" template image to gallery.');
    } else {
      _showMessage('Could not save template image.');
    }
  }

  Future<void> _copyTemplateSticker() async {
    final pngBytes = await _captureCurrentTemplatePng();
    if (!mounted) return;
    if (pngBytes == null) {
      _showMessage('Unable to render template image. Please try again.');
      return;
    }

    final copiedImage = await _shareService.copyTemplateImageToClipboard(
      pngBytes: pngBytes,
      activityId: widget.activity.id,
      variantSlug: _currentTemplateType.slug,
    );
    if (!mounted) return;

    if (copiedImage) {
      _showMessage('Template image copied to clipboard — ready to paste!');
      return;
    }

    await Clipboard.setData(ClipboardData(text: _shareSummaryText));
    if (!mounted) return;
    _showMessage(
      'Image clipboard unavailable on this platform; summary copied instead.',
    );
  }

  Future<void> _shareToChannel(_ShareChannel channel) async {
    await _shareImageWithTarget(androidPackageName: channel.androidPackageName);
  }

  Future<void> _shareToInstalledTarget(ActivityShareTarget target) async {
    await _shareImageWithTarget(
      androidPackageName: target.packageName,
      androidActivityName: target.activityName,
    );
  }

  Future<void> _shareImageWithTarget({
    String? androidPackageName,
    String? androidActivityName,
  }) async {
    final pngBytes = await _captureCurrentTemplatePng();
    if (!mounted) return;
    if (pngBytes == null) {
      _showMessage('Unable to render template image. Please try again.');
      return;
    }

    final caption = _options.includeCaption ? _shareSummaryText : '';
    final ok = await _shareService.shareTemplateImage(
      pngBytes: pngBytes,
      activityId: widget.activity.id,
      variantSlug: _currentTemplateType.slug,
      caption: caption,
      subject: widget.activity.effectiveTitle,
      androidPackageName: androidPackageName,
      androidActivityName: androidActivityName,
    );
    if (!mounted) return;
    if (!ok) {
      _showMessage('Could not open share sheet on this device.');
    }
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
    final installedFuture = _shareService.getInstalledImageTargets();
    const channels = <_ShareChannel>[
      _ShareChannel('Link', Icons.link_rounded),
      _ShareChannel(
        'WhatsApp',
        Icons.chat_rounded,
        androidPackageName: 'com.whatsapp',
      ),
      _ShareChannel(
        'Instagram\nStories',
        Icons.auto_awesome_rounded,
        androidPackageName: 'com.instagram.android',
      ),
      _ShareChannel(
        'Instagram\nFeed',
        Icons.grid_on_rounded,
        androidPackageName: 'com.instagram.android',
      ),
      _ShareChannel(
        'Instagram\nMessages',
        Icons.send_rounded,
        androidPackageName: 'com.instagram.android',
      ),
      _ShareChannel(
        'Telegram',
        Icons.near_me_rounded,
        androidPackageName: 'org.telegram.messenger',
      ),
      _ShareChannel(
        'LINE',
        Icons.chat_bubble_rounded,
        androidPackageName: 'jp.naver.line.android',
      ),
      _ShareChannel(
        'Discord',
        Icons.headset_mic_rounded,
        androidPackageName: 'com.discord',
      ),
      _ShareChannel(
        'Facebook',
        Icons.public_rounded,
        androidPackageName: 'com.facebook.katana',
      ),
      _ShareChannel(
        'TikTok',
        Icons.music_note_rounded,
        androidPackageName: 'com.zhiliaoapp.musically',
      ),
      _ShareChannel(
        'X\nPost',
        Icons.alternate_email_rounded,
        androidPackageName: 'com.twitter.android',
      ),
      _ShareChannel(
        'X\nChat',
        Icons.chat_bubble_outline_rounded,
        androidPackageName: 'com.twitter.android',
      ),
      _ShareChannel(
        'Gmail',
        Icons.mail_outline_rounded,
        androidPackageName: 'com.google.android.gm',
      ),
      _ShareChannel('More Apps', Icons.ios_share_rounded),
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.45,
          maxChildSize: 0.92,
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
                      padding: EdgeInsets.fromLTRB(20, 14, 20, 10),
                      child: Text(
                        'Share via',
                        style: TextStyle(
                          color: Styles.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    FutureBuilder<List<ActivityShareTarget>>(
                      future: installedFuture,
                      builder: (context, snapshot) {
                        final targets = snapshot.data ?? const [];
                        if (targets.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.fromLTRB(20, 2, 20, 8),
                              child: Text(
                                'INSTALLED APPS',
                                style: TextStyle(
                                  color: Styles.textMuted,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            SizedBox(
                              height: 86,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                itemCount: targets.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, index) {
                                  final target = targets[index];
                                  return InkWell(
                                    key: Key(
                                      'installed_app_${target.packageName}',
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      Radii.field,
                                    ),
                                    onTap: () {
                                      Navigator.of(sheetContext).pop();
                                      _shareToInstalledTarget(target);
                                    },
                                    child: Container(
                                      width: 74,
                                      padding: const EdgeInsets.all(8),
                                      decoration: Styles.cardDecoration(
                                        radius: Radii.field,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          if (target.iconBytes.isNotEmpty)
                                            ClipOval(
                                              child: Image.memory(
                                                target.iconBytes,
                                                width: 32,
                                                height: 32,
                                                fit: BoxFit.cover,
                                              ),
                                            )
                                          else
                                            const CircleAvatar(
                                              radius: 16,
                                              backgroundColor:
                                                  Styles.surfaceHighlight,
                                              child: Icon(
                                                Icons.apps_rounded,
                                                color: Styles.primaryLight,
                                                size: 18,
                                              ),
                                            ),
                                          const SizedBox(height: 6),
                                          Flexible(
                                            child: Text(
                                              target.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: Styles.textPrimary,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        );
                      },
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
                              mainAxisExtent: 118,
                            ),
                        itemCount: channels.length,
                        itemBuilder: (context, index) {
                          final channel = channels[index];
                          return InkWell(
                            borderRadius: BorderRadius.circular(Radii.field),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              if (channel.label == 'Link') {
                                _copyLink();
                              } else {
                                _shareToChannel(channel);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                              decoration: Styles.cardDecoration(
                                radius: Radii.field,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: Styles.surfaceHighlight,
                                    child: Icon(
                                      channel.icon,
                                      color: Styles.primaryLight,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Flexible(
                                    child: Text(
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
    final types = ActivityShareTemplateType.values;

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
        actions: [
          IconButton(
            key: const Key('preview_share_link_button'),
            icon: const Icon(Icons.open_in_new),
            tooltip: 'Preview web share link',
            onPressed: _openShareLinkPreview,
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: types.length,
              onPageChanged: (index) =>
                  setState(() => _selectedTemplate = index),
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  child: ActivityShareTemplateCard(
                    activity: widget.activity,
                    templateType: types[index],
                    options: _options,
                    repaintBoundaryKey: _templateKeys[index],
                  ),
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < types.length; i++)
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
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilterChip(
                  key: const Key('share_toggle_visual'),
                  label: Text(
                    widget.activity.isStrengthActivity
                        ? 'Show Muscles'
                        : 'Show Route',
                  ),
                  selected: _options.showVisual,
                  selectedColor: Styles.primary.withValues(alpha: 0.24),
                  backgroundColor: Styles.surfaceElevated,
                  checkmarkColor: Styles.primaryLight,
                  labelStyle: TextStyle(
                    color: _options.showVisual
                        ? Styles.textPrimary
                        : Styles.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: _options.showVisual
                        ? Styles.primaryLight
                        : Styles.border,
                  ),
                  onSelected: (v) => setState(
                    () => _options = _options.copyWith(showVisual: v),
                  ),
                ),
                FilterChip(
                  key: const Key('share_toggle_caption'),
                  label: const Text('Include Caption'),
                  selected: _options.includeCaption,
                  selectedColor: Styles.primary.withValues(alpha: 0.24),
                  backgroundColor: Styles.surfaceElevated,
                  checkmarkColor: Styles.primaryLight,
                  labelStyle: TextStyle(
                    color: _options.includeCaption
                        ? Styles.textPrimary
                        : Styles.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: _options.includeCaption
                        ? Styles.primaryLight
                        : Styles.border,
                  ),
                  onSelected: (v) => setState(
                    () => _options = _options.copyWith(includeCaption: v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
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
                      onTap: _copyLink,
                    ),
                  ),
                  Expanded(
                    child: _ShareBottomButton(
                      icon: Icons.download_rounded,
                      label: 'Save',
                      onTap: _saveTemplateToGallery,
                    ),
                  ),
                  Expanded(
                    child: _ShareBottomButton(
                      icon: Icons.copy_all_rounded,
                      label: 'Copy sticker',
                      onTap: _copyTemplateSticker,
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
  final String? androidPackageName;

  const _ShareChannel(this.label, this.icon, {this.androidPackageName});
}
