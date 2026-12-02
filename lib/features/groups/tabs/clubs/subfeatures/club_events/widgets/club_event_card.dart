import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/extensions/int_extensions.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/event_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/utils/event_date_format.dart';

class ClubEventCard extends StatelessWidget {
  final Event event;
  final DateTime displayDate;
  final bool isPast;
  final VoidCallback onTap;

  const ClubEventCard({
    super.key,
    required this.event,
    required this.displayDate,
    required this.onTap,
    this.isPast = false,
  });

  Color get _kindColor {
    if (isPast) return Styles.textMuted;
    switch (event.kind.id) {
      case 'workout':
        return Styles.secondary;
      case 'competition':
        return Styles.primary;
      default:
        return Styles.primaryLight;
    }
  }

  String _formatDistance() {
    final d = event.distance!;
    final text = d == d.roundToDouble() ? d.toStringAsFixed(0) : d.toString();
    return '$text ${event.distanceUnit.label}';
  }

  String get _dateStamp {
    final day = weekdayShort(displayDate.weekday).toUpperCase();
    final month = monthShort(displayDate.month).toUpperCase();
    return '$day, ${displayDate.day} $month \u00b7 ${formatClock24(displayDate)}';
  }

  String get _goingLabel {
    if (event.attendeeCount <= 0) return 'Open RSVP';
    return '${event.attendeeCount} going';
  }

  String get _hostLabel {
    final members = event.clubMemberCount;
    if (members == null) return event.clubName;
    return '${event.clubName} \u00b7 ${members.withThousands}';
  }

  String get _clubInitial {
    final trimmed = event.clubName.trim();
    return trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final kindAccent = _kindColor;
    final attendingActive = !isPast && event.isAttending;

    return Container(
      decoration: Styles.cardDecoration(
        radius: 16,
        borderColor: attendingActive
            ? Styles.borderGlow.withValues(alpha: 0.55)
            : Styles.border,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 3.5, color: kindAccent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              event.sport?.icon ?? event.kind.icon,
                              size: 14,
                              color: kindAccent,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${(event.sport?.name ?? event.kind.name).toUpperCase()} \u00b7 ${event.kind.name.toUpperCase()}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: kindAccent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: Styles.surfaceElevated,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Styles.border),
                              ),
                              child: Text(
                                _dateStamp,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Styles.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                event.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                  color: isPast
                                      ? Styles.textMuted
                                      : Styles.textPrimary,
                                ),
                              ),
                            ),
                            if (attendingActive) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Styles.primary.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Styles.primaryLight.withValues(
                                      alpha: 0.55,
                                    ),
                                  ),
                                ),
                                child: const Text(
                                  'GOING',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    color: Styles.primaryLight,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(
                              event.isVirtual
                                  ? Icons.public
                                  : Icons.place_outlined,
                              size: 14,
                              color: Styles.textMuted,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                event.distance != null
                                    ? '${event.placeLabel} \u00b7 ${_formatDistance()}'
                                    : event.placeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Styles.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 11),
                        const Divider(height: 1, color: Styles.divider),
                        const SizedBox(height: 9),
                        Row(
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: Styles.coverFor(event.clubId),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _clubInitial,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Styles.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _hostLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: Styles.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.people_outline,
                              size: 14,
                              color: attendingActive
                                  ? Styles.primaryLight
                                  : Styles.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _goingLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: attendingActive
                                    ? Styles.primaryLight
                                    : Styles.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
