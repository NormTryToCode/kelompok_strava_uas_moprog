import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/live_location_beacon_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// User action returned from [showLiveLocationSheet].
enum LiveLocationSheetAction { start, stop, none }

/// Opens the Live Location Beacon sheet for starting, sharing, or stopping live GPS sharing.
Future<LiveLocationSheetAction?> showLiveLocationSheet(
  BuildContext context, {
  LiveBeaconSession? activeSession,
  required String sportName,
  required Future<void> Function(String url) onShareLink,
}) {
  return showModalBottomSheet<LiveLocationSheetAction>(
    context: context,
    backgroundColor: Styles.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (sheetContext) {
      final isActive = activeSession != null && activeSession.isActive;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Share Live Location',
                      style: TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Styles.success.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(Radii.chip),
                        border: Border.all(color: Styles.success),
                      ),
                      child: const Text(
                        'LIVE',
                        style: TextStyle(
                          color: Styles.success,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Styles.textSecondary),
                    onPressed: () =>
                        Navigator.of(sheetContext)
                            .pop(LiveLocationSheetAction.none),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (!isActive) ...[
                Text(
                  'Broadcast your real-time $sportName coordinates to a private GitHub Pages beacon link while recording.',
                  style: const TextStyle(
                    color: Styles.textSecondary,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const Key('start_live_beacon_button'),
                  onPressed: () =>
                      Navigator.of(sheetContext)
                          .pop(LiveLocationSheetAction.start),
                  style: FilledButton.styleFrom(
                    backgroundColor: Styles.primary,
                    foregroundColor: Styles.canvas,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.button),
                    ),
                  ),
                  icon: const Icon(Icons.sensors, size: 18),
                  label: const Text(
                    'Start Live Beacon',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ] else ...[
                const Text(
                  'Beacon Link',
                  style: TextStyle(
                    color: Styles.primaryLight,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Styles.fieldFill,
                    borderRadius: BorderRadius.circular(Radii.field),
                    border: Border.all(color: Styles.border),
                  ),
                  child: SelectableText(
                    activeSession.shareUrl,
                    key: const Key('live_beacon_url_text'),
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
                      child: OutlinedButton.icon(
                        key: const Key('copy_live_beacon_button'),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: activeSession.shareUrl),
                          );
                          if (!sheetContext.mounted) return;
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            const SnackBar(
                              content: Text('Live beacon link copied.'),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Styles.textPrimary,
                          side: const BorderSide(color: Styles.borderStrong),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(Radii.button),
                          ),
                        ),
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('Copy Link'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => onShareLink(activeSession.shareUrl),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Styles.primaryLight,
                          side: const BorderSide(color: Styles.borderStrong),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(Radii.button),
                          ),
                        ),
                        icon: const Icon(Icons.share, size: 16),
                        label: const Text('Share'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final uri = Uri.tryParse(activeSession.shareUrl);
                    if (uri != null) {
                      try {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      } catch (_) {}
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Styles.textPrimary,
                    side: const BorderSide(color: Styles.borderStrong),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.button),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_browser, size: 16),
                  label: const Text('Open Web Viewer'),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const Key('stop_live_beacon_button'),
                  onPressed: () =>
                      Navigator.of(sheetContext)
                          .pop(LiveLocationSheetAction.stop),
                  style: FilledButton.styleFrom(
                    backgroundColor: Styles.danger,
                    foregroundColor: Styles.textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.button),
                    ),
                  ),
                  icon: const Icon(Icons.stop_circle_outlined, size: 18),
                  label: const Text(
                    'Stop Beacon',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
