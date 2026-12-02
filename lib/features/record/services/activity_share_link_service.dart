import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_link_codec.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_template.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';

/// Result of generating a shareable web link and deep link for an activity.
class ActivityShareLinkResult {
  final String shareUrl;
  final String deepLinkUrl;
  final SharedActivityPayload payload;
  final bool syncedToCloud;

  const ActivityShareLinkResult({
    required this.shareUrl,
    required this.deepLinkUrl,
    required this.payload,
    required this.syncedToCloud,
  });
}

/// Generates stateless GitHub Pages share links and best-effort Firestore snapshots.
class ActivityShareLinkService {
  final String baseUrl;
  final FirebaseFirestore? firestore;

  const ActivityShareLinkService({
    this.baseUrl = ActivityShareLinkCodec.defaultWebViewerBaseUrl,
    this.firestore,
  });

  Future<ActivityShareLinkResult> createShareableLink(
    RecordedActivityModel activity, {
    ActivityShareTemplateType templateType = ActivityShareTemplateType.neonGlow,
  }) async {
    final payload = SharedActivityPayload.fromActivity(
      activity,
      templateType: templateType,
    );
    final shareUrl = ActivityShareLinkCodec.buildShareUrl(
      activity,
      templateType: templateType,
      baseUrl: baseUrl,
    );
    final deepLinkUrl = ActivityShareLinkCodec.buildDeepLink(
      activity,
      templateType: templateType,
    );

    var syncedToCloud = false;
    try {
      final db = firestore ?? FirebaseFirestore.instance;
      await db.collection('shared_activities').doc(activity.id).set({
        ...payload.toJson(),
        'shareUrl': shareUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      syncedToCloud = true;
    } catch (_) {
      // Stateless #a= payload in shareUrl remains valid even when offline
      // or when Firebase is not initialized (e.g. headless widget tests).
      syncedToCloud = false;
    }

    return ActivityShareLinkResult(
      shareUrl: shareUrl,
      deepLinkUrl: deepLinkUrl,
      payload: payload,
      syncedToCloud: syncedToCloud,
    );
  }
}
