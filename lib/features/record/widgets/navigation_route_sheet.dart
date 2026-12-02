import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/utils/activity_format.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/route_navigation_service.dart';

/// Result returned from [showNavigationRouteSheet].
sealed class NavigationSheetResult {
  const NavigationSheetResult();
}

class SelectSavedRouteResult extends NavigationSheetResult {
  final NavigationTarget target;
  const SelectSavedRouteResult(this.target);
}

class PickDestinationOnMapResult extends NavigationSheetResult {
  const PickDestinationOnMapResult();
}

class ClearNavigationResult extends NavigationSheetResult {
  const ClearNavigationResult();
}

/// Opens the tracker Navigation route selector sheet.
Future<NavigationSheetResult?> showNavigationRouteSheet(
  BuildContext context, {
  required List<RecordedActivityModel> recordedActivities,
  NavigationTarget? activeTarget,
}) {
  final gpsActivities = recordedActivities
      .where((a) => a.routePoints.length >= 2)
      .toList(growable: false);

  return showModalBottomSheet<NavigationSheetResult>(
    context: context,
    backgroundColor: Styles.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (sheetContext) {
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
                      'Route Navigation',
                      style: TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Styles.textSecondary),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              if (activeTarget != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Styles.surfaceHighlight,
                    borderRadius: BorderRadius.circular(Radii.field),
                    border: Border.all(color: Styles.borderGlow),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.navigation,
                        color: Styles.primaryLight,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeTarget.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Styles.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${activeTarget.totalDistanceKm.toStringAsFixed(2)} km • ${activeTarget.sourceLabel}',
                              style: const TextStyle(
                                color: Styles.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        key: const Key('clear_navigation_button'),
                        onPressed: () => Navigator.of(
                          sheetContext,
                        ).pop(const ClearNavigationResult()),
                        child: const Text(
                          'Clear Route',
                          style: TextStyle(
                            color: Styles.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton.icon(
                key: const Key('pick_destination_on_map_button'),
                onPressed: () => Navigator.of(
                  sheetContext,
                ).pop(const PickDestinationOnMapResult()),
                style: FilledButton.styleFrom(
                  backgroundColor: Styles.primary,
                  foregroundColor: Styles.canvas,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.button),
                  ),
                ),
                icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                label: const Text(
                  'Pick Destination on Map',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Follow a Saved Route',
                style: TextStyle(
                  color: Styles.primaryLight,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (gpsActivities.isEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Styles.fieldFill,
                    borderRadius: BorderRadius.circular(Radii.field),
                    border: Border.all(color: Styles.border),
                  ),
                  child: const Text(
                    'No saved GPS routes yet. Complete an outdoor activity or pick a destination on the map.',
                    style: TextStyle(
                      color: Styles.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: gpsActivities.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final activity = gpsActivities[index];
                      final target = RouteNavigationService.fromRecordedActivity(
                        activity,
                      );
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Styles.fieldFill,
                          borderRadius: BorderRadius.circular(Radii.field),
                          border: Border.all(color: Styles.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activity.effectiveTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Styles.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${activity.distanceKm.toStringAsFixed(2)} km • ${formatDate(activity.startedAt)}',
                                    style: const TextStyle(
                                      color: Styles.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton(
                              key: Key('follow_route_${activity.id}'),
                              onPressed: target == null
                                  ? null
                                  : () => Navigator.of(
                                        sheetContext,
                                      ).pop(SelectSavedRouteResult(target)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Styles.primaryLight,
                                side: const BorderSide(
                                  color: Styles.borderStrong,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    Radii.button,
                                  ),
                                ),
                              ),
                              child: const Text('Follow'),
                            ),
                          ],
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
}
