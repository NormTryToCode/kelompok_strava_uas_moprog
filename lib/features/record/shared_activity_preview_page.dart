import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_link_codec.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_template.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/activity_share_template_card.dart';
import 'package:url_launcher/url_launcher.dart';

/// In-app preview and decoder for stateless GitHub Pages & deep-link share URLs.
class SharedActivityPreviewPage extends StatefulWidget {
  final RecordedActivityModel? activity;
  final ActivityShareTemplateType initialTemplateType;
  final String? initialShareUrl;
  final ActivityShareOptions shareOptions;

  const SharedActivityPreviewPage({
    super.key,
    this.activity,
    this.initialTemplateType = ActivityShareTemplateType.neonGlow,
    this.initialShareUrl,
    this.shareOptions = const ActivityShareOptions(),
  });

  @override
  State<SharedActivityPreviewPage> createState() =>
      _SharedActivityPreviewPageState();
}

class _SharedActivityPreviewPageState extends State<SharedActivityPreviewPage> {
  final TextEditingController _decodeController = TextEditingController();
  RecordedActivityModel? _previewActivity;
  late ActivityShareTemplateType _templateType;
  String _shareUrl = '';

  @override
  void initState() {
    super.initState();
    _templateType = widget.initialTemplateType;

    if (widget.initialShareUrl != null &&
        widget.initialShareUrl!.trim().isNotEmpty) {
      _shareUrl = widget.initialShareUrl!.trim();
      final decoded = ActivityShareLinkCodec.decodeUrl(_shareUrl);
      if (decoded != null) {
        _previewActivity = decoded.toPreviewModel();
        _templateType = decoded.templateType;
      }
    }

    if (_previewActivity == null && widget.activity != null) {
      _previewActivity = widget.activity;
      if (_shareUrl.isEmpty) {
        _shareUrl = ActivityShareLinkCodec.buildShareUrl(
          widget.activity!,
          templateType: _templateType,
        );
      }
    }
  }

  @override
  void dispose() {
    _decodeController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Styles.danger : Styles.surfaceElevated,
      ),
    );
  }

  Future<void> _copyLink() async {
    if (_shareUrl.isEmpty) {
      _showMessage('No share link available to copy.', isError: true);
      return;
    }
    await Clipboard.setData(ClipboardData(text: _shareUrl));
    _showMessage('Share link copied.');
  }

  Future<void> _openInBrowser() async {
    if (_shareUrl.isEmpty) {
      _showMessage('No share link available to open.', isError: true);
      return;
    }
    final uri = Uri.tryParse(_shareUrl);
    if (uri == null) {
      _showMessage('Invalid share link URL.', isError: true);
      return;
    }
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _showMessage('Could not open browser for this link.', isError: true);
      }
    } catch (_) {
      _showMessage('Could not open browser for this link.', isError: true);
    }
  }

  void _decodeFriendLink() {
    final raw = _decodeController.text.trim();
    final decoded = ActivityShareLinkCodec.decodeUrl(raw);
    if (decoded == null) {
      _showMessage(
        'Invalid STRIDE share link. Paste a #a= or stride:// link.',
        isError: true,
      );
      return;
    }

    final model = decoded.toPreviewModel();
    setState(() {
      _previewActivity = model;
      _templateType = decoded.templateType;
      _shareUrl = ActivityShareLinkCodec.buildShareUrl(
        model,
        templateType: decoded.templateType,
      );
    });
    _showMessage('Loaded shared activity: ${model.effectiveTitle}');
  }

  @override
  Widget build(BuildContext context) {
    final preview = _previewActivity;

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
          'Web Share Preview',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (preview != null)
                SizedBox(
                  height: 360,
                  child: ActivityShareTemplateCard(
                    activity: preview,
                    templateType: _templateType,
                    options: widget.shareOptions,
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Styles.surface,
                    borderRadius: BorderRadius.circular(Radii.card),
                    border: Border.all(color: Styles.border),
                  ),
                  child: const Text(
                    'Paste a STRIDE share link below to preview a shared workout.',
                    style: TextStyle(color: Styles.textSecondary),
                  ),
                ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Styles.surface,
                  borderRadius: BorderRadius.circular(Radii.card),
                  border: Border.all(color: Styles.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GitHub Pages Share URL',
                      style: TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Styles.fieldFill,
                        borderRadius: BorderRadius.circular(Radii.field),
                        border: Border.all(color: Styles.border),
                      ),
                      child: SelectableText(
                        _shareUrl.isEmpty ? 'No link generated yet' : _shareUrl,
                        key: const Key('share_preview_url_text'),
                        style: const TextStyle(
                          color: Styles.primaryLight,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key('preview_copy_link_button'),
                            onPressed: _copyLink,
                            style: FilledButton.styleFrom(
                              backgroundColor: Styles.primary,
                              foregroundColor: Styles.canvas,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  Radii.button,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.copy, size: 18),
                            label: const Text('Copy Link'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _openInBrowser,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Styles.textPrimary,
                              side: const BorderSide(
                                color: Styles.borderStrong,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  Radii.button,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.open_in_browser, size: 18),
                            label: const Text('Open in Browser'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Styles.surface,
                  borderRadius: BorderRadius.circular(Radii.card),
                  border: Border.all(color: Styles.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Decode Friend's Share Link",
                      style: TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('decode_share_link_input'),
                      controller: _decodeController,
                      style: const TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 13,
                      ),
                      decoration: InputDecoration(
                        hintText: 'https://normtrytocode.github.io/...#a=...',
                        hintStyle: const TextStyle(color: Styles.textMuted),
                        filled: true,
                        fillColor: Styles.fieldFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(Radii.field),
                          borderSide: const BorderSide(color: Styles.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(Radii.field),
                          borderSide: const BorderSide(color: Styles.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(Radii.field),
                          borderSide: const BorderSide(color: Styles.primary),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('decode_share_link_button'),
                        onPressed: _decodeFriendLink,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Styles.primaryLight,
                          side: const BorderSide(color: Styles.borderStrong),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(Radii.button),
                          ),
                        ),
                        icon: const Icon(Icons.qr_code_scanner, size: 18),
                        label: const Text('Preview'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
