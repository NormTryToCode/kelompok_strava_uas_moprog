import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/app_brand.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/race_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/utils/event_date_format.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/widgets/sheet_handle.dart';

class RaceBibSheet extends StatelessWidget {
  final Race race;
  final String? participantName;

  const RaceBibSheet({
    super.key,
    required this.race,
    this.participantName,
  });

  static Future<void> open(BuildContext context, Race race) {
    final user = FirebaseAuth.instance.currentUser;
    final name = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!.trim()
        : (user?.email?.split('@').first ?? 'Stride Athlete');

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Styles.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => RaceBibSheet(race: race, participantName: name),
    );
  }

  String get _bibNumber {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'athlete';
    final hash = Object.hash(race.id, uid).abs() % 9000 + 1000;
    return 'STR-$hash';
  }

  @override
  Widget build(BuildContext context) {
    final athlete = participantName ?? 'Stride Athlete';
    final bib = _bibNumber;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(margin: EdgeInsets.only(bottom: 16)),
            RaceBibCard(
              race: race,
              athleteName: athlete,
              bibNumber: bib,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final summary =
                          '${AppBrand.wordmark} Race Bib $bib | ${race.title} '
                          '(${race.distanceRangeLabel}) - ${formatDate(race.startDate)}, ${race.city}';
                      await Clipboard.setData(ClipboardData(text: summary));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Race bib copied')),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Styles.textPrimary,
                      side: const BorderSide(color: Styles.borderStrong),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.button),
                      ),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: const Text(
                      'Copy Bib',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: Styles.primary,
                      foregroundColor: Styles.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.button),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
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

class RaceBibCard extends StatelessWidget {
  final Race race;
  final String athleteName;
  final String bibNumber;

  const RaceBibCard({
    super.key,
    required this.race,
    required this.athleteName,
    required this.bibNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: Styles.cardDecoration(
        radius: 22,
        highlighted: true,
        withGlow: true,
        borderColor: Styles.borderGlow.withValues(alpha: 0.65),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              gradient: Styles.coverFor(race.id),
            ),
            child: Row(
              children: [
                const Text(
                  AppBrand.wordmark,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: Styles.textPrimary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Styles.canvas.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Styles.borderStrong),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        race.sport.icon,
                        size: 13,
                        color: Styles.primaryLight,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        race.distanceRangeLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Styles.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            child: Column(
              children: [
                Text(
                  race.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Styles.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  bibNumber,
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3.5,
                    color: Styles.primaryLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  athleteName.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: Styles.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: Styles.divider),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _BibMeta(
                        label: 'DATE',
                        value: formatDate(race.startDate),
                      ),
                    ),
                    Expanded(
                      child: _BibMeta(
                        label: 'LOCATION',
                        value: race.city,
                        alignEnd: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BibMeta extends StatelessWidget {
  final String label;
  final String value;
  final bool alignEnd;

  const _BibMeta({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: Styles.textMuted,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: Styles.textSecondary,
          ),
        ),
      ],
    );
  }
}