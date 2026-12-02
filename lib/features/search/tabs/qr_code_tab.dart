import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/app_brand.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/search/widgets/qr_placeholder_painter.dart';
import 'package:share_plus/share_plus.dart';

class QrCodeTab extends StatelessWidget {
  final String username;

  const QrCodeTab({super.key, this.username = 'you'});

  String _resolveHandle() {
    if (username != 'you' && username.trim().isNotEmpty) {
      return username.trim();
    }
    try {
      final user = FirebaseAuth.instance.currentUser;
      final name = user?.displayName?.trim();
      if (name != null && name.isNotEmpty) {
        return name.toLowerCase().replaceAll(RegExp(r'\s+'), '');
      }
      final emailPrefix = user?.email?.split('@').first.trim();
      if (emailPrefix != null && emailPrefix.isNotEmpty) {
        return emailPrefix.toLowerCase();
      }
    } catch (_) {}
    return username;
  }

  String _buildInviteUrl(String handle) => '${AppBrand.inviteLink}/$handle';

  Future<void> _copyLink(BuildContext context, String handle) async {
    final link = _buildInviteUrl(handle);
    await Clipboard.setData(ClipboardData(text: link));
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        content: Text('Profile invite link copied'),
      ),
    );
  }

  Future<void> _shareLink(BuildContext context, String handle) async {
    final link = _buildInviteUrl(handle);
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: 'Follow @$handle on ${AppBrand.name}: $link',
          subject: 'Join me on ${AppBrand.name}',
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      await _copyLink(context, handle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final handle = _resolveHandle();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: CustomPaint(
                key: const Key('qr-code'),
                size: const Size(200, 200),
                painter: QrPlaceholderPainter(seed: handle),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Your QR code',
              style: TextStyle(
                color: Styles.primaryLight,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '@$handle',
              style: const TextStyle(
                color: Styles.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Share your profile link or let friends scan this code to follow you',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: () => _shareLink(context, handle),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Share Link'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Styles.primary,
                    foregroundColor: Styles.textPrimary,
                    shape: const StadiumBorder(),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => _copyLink(context, handle),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy Link'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Styles.primaryLight,
                    side: const BorderSide(color: Styles.borderStrong),
                    shape: const StadiumBorder(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}