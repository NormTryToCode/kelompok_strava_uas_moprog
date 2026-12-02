import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';

class CreateClubBar extends StatelessWidget {
  final VoidCallback onCreate;

  const CreateClubBar({super.key, required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: Styles.cardDecoration(
        radius: 16,
        highlighted: true,
        withGlow: false,
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Styles.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Styles.primaryLight.withValues(alpha: 0.35),
                ),
              ),
              child: const Icon(
                Icons.groups_outlined,
                size: 22,
                color: Styles.primaryLight,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Start your own club',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Styles.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Host events, races & challenges',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Styles.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: Colors.transparent,
              child: Ink(
                decoration: Styles.buttonDecoration(
                  radius: Radii.chip,
                  withGlow: false,
                ),
                child: InkWell(
                  onTap: onCreate,
                  borderRadius: BorderRadius.circular(Radii.chip),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, size: 16, color: Styles.textPrimary),
                        SizedBox(width: 4),
                        Text(
                          'Create',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Styles.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
