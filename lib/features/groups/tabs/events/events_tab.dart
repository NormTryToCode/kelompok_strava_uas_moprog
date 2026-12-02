import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/extensions/int_extensions.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/event_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/race_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/event_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/race_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/events/browse_events_page.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/events/event_detail_page.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/events/race_detail_page.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/events/races_page.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/events/widgets/races_3d_carousel.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/events/widgets/upcoming_event_hero_card.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/utils/event_date_format.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/widgets/count_pill.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/widgets/icon_bubble.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/services/location_photo_service.dart';

enum _EventsSectionMode { clubEvents, races }

class EventsTab extends ConsumerStatefulWidget {
  const EventsTab({super.key});

  @override
  ConsumerState<EventsTab> createState() => _EventsTabState();
}

class _EventsTabState extends ConsumerState<EventsTab> {
  _EventsSectionMode _mode = _EventsSectionMode.clubEvents;

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(eventsProvider);
    final races = ref.watch(racesProvider).valueOrNull ?? const <Race>[];
    final now = DateTime.now();

    return eventsAsync.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(color: Styles.primary)),
      error: (_, _) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IconBubble(Icons.error_outline, size: 54),
              const SizedBox(height: 12),
              const Text(
                'Could not load events.',
                style: TextStyle(fontSize: 15, color: Styles.textSecondary),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => ref.invalidate(eventsProvider),
                style: TextButton.styleFrom(
                  foregroundColor: Styles.primaryLight,
                ),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
      data: (allEvents) {
        final upcoming =
            allEvents.where((e) => !e.startsAt.isBefore(now)).toList()
              ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
        final joinedUpcoming = upcoming.where((e) => e.isAttending).toList();
        final registeredRaces = races.where((r) => r.isRegistered).toList();

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final viewportH = constraints.maxHeight;
            final gridCols = width >= 600 ? 3 : 2;
            final heroCardWidth = (width * 0.80).clamp(260.0, 340.0);

            const double eventGridExtent = 176.0;
            const double gridGap = 14.0;
            const double heroContentH = 124.0;
            final hasJoined = joinedUpcoming.isNotEmpty;

            final fixedChromeH = 6 + 48 + 16 + 26 + 10 + 22 + 24 + 10;
            final heroBannerH = hasJoined
                ? (viewportH -
                          fixedChromeH -
                          heroContentH -
                          eventGridExtent -
                          gridGap)
                      .clamp(120.0, 200.0)
                : 146.0;
            final heroTotalH = heroBannerH + heroContentH;

            return ListView(
              padding: const EdgeInsets.fromLTRB(0, 6, 0, 28),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _ModeSwitchBar(
                    selected: _mode,
                    eventCount: upcoming.length,
                    raceCount: races.length,
                    onChanged: (next) => setState(() => _mode = next),
                  ),
                ),
                const SizedBox(height: 16),
                if (_mode == _EventsSectionMode.clubEvents) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Your upcoming',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Styles.textPrimary,
                            ),
                          ),
                        ),
                        if (joinedUpcoming.isNotEmpty)
                          CountPill(count: joinedUpcoming.length),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (joinedUpcoming.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _EmptyJoinedEventsCard(
                        onExplore: () => BrowseEventsPage.open(context),
                      ),
                    )
                  else if (joinedUpcoming.length == 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: UpcomingEventHeroCard(
                        event: joinedUpcoming.first,
                        bannerHeight: heroBannerH,
                        onTap: () =>
                            EventDetailPage.open(context, joinedUpcoming.first),
                      ),
                    )
                  else
                    SizedBox(
                      height: heroTotalH,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: joinedUpcoming.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, index) {
                          final event = joinedUpcoming[index];
                          return UpcomingEventHeroCard(
                            width: heroCardWidth,
                            bannerHeight: heroBannerH,
                            event: event,
                            onTap: () => EventDetailPage.open(context, event),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 22),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Local club events',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Styles.textPrimary,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => BrowseEventsPage.open(context),
                          style: TextButton.styleFrom(
                            foregroundColor: Styles.primaryLight,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'See all',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: 2),
                              Icon(Icons.chevron_right, size: 17),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (upcoming.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: _EmptyLocalEventsCard(),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: upcoming.take(4).length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: gridCols,
                          mainAxisSpacing: gridGap,
                          crossAxisSpacing: 10,
                          mainAxisExtent: eventGridExtent,
                        ),
                        itemBuilder: (_, index) {
                          final event = upcoming[index];
                          return _CompactEventGridCard(
                            event: event,
                            onTap: () => EventDetailPage.open(context, event),
                          );
                        },
                      ),
                    ),
                  if (races.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _RacesTeaserBanner(
                        raceCount: races.length,
                        nextRaceTitle: races.first.title,
                        onTap: () =>
                            setState(() => _mode = _EventsSectionMode.races),
                      ),
                    ),
                  ],
                ] else ...[
                  if (registeredRaces.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'My Registered Races',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Styles.textPrimary,
                              ),
                            ),
                          ),
                          CountPill(count: registeredRaces.length),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 92,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: registeredRaces.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, index) {
                          final race = registeredRaces[index];
                          return _RegisteredRaceStripCard(
                            race: race,
                            width: registeredRaces.length == 1
                                ? width - 32
                                : (width * 0.74).clamp(240.0, 310.0),
                            onTap: () => RaceDetailPage.open(context, race),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Featured Races',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Styles.textPrimary,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => RacesPage.open(context),
                          style: TextButton.styleFrom(
                            foregroundColor: Styles.primaryLight,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Explore all',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: 2),
                              Icon(Icons.chevron_right, size: 17),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (races.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: _EmptyLocalEventsCard(),
                    )
                  else ...[
                    Races3DCarousel(
                      races: races,
                      onRaceTap: (race) => RaceDetailPage.open(context, race),
                    ),
                    const SizedBox(height: 22),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Quick Race Calendar',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Styles.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: races.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: gridCols,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: 140,
                        ),
                        itemBuilder: (_, index) {
                          final race = races[index];
                          return _CompactRaceTile(
                            race: race,
                            onTap: () => RaceDetailPage.open(context, race),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class _ModeSwitchBar extends StatelessWidget {
  final _EventsSectionMode selected;
  final int eventCount;
  final int raceCount;
  final ValueChanged<_EventsSectionMode> onChanged;

  const _ModeSwitchBar({
    required this.selected,
    required this.eventCount,
    required this.raceCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Styles.surface,
        borderRadius: BorderRadius.circular(Radii.button),
        border: Border.all(color: Styles.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModePill(
              icon: Icons.event_available_outlined,
              label: 'Club Events',
              count: eventCount,
              selected: selected == _EventsSectionMode.clubEvents,
              onTap: () => onChanged(_EventsSectionMode.clubEvents),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _ModePill(
              icon: Icons.flag_outlined,
              label: 'Races',
              count: raceCount,
              selected: selected == _EventsSectionMode.races,
              onTap: () => onChanged(_EventsSectionMode.races),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _ModePill({
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Styles.surfaceHighlight : Colors.transparent,
      borderRadius: BorderRadius.circular(Radii.button - 3),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: selected
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(Radii.button - 3),
                  border: Border.all(
                    color: Styles.primary.withValues(alpha: 0.65),
                  ),
                )
              : null,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Styles.primaryLight : Styles.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? Styles.textPrimary : Styles.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? Styles.primary.withValues(alpha: 0.28)
                      : Styles.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? Styles.primaryLight
                        : Styles.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactEventGridCard extends ConsumerWidget {
  final Event event;
  final VoidCallback onTap;

  const _CompactEventGridCard({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = event.startsAt;
    final dateTag =
        '${d.day} ${monthShort(d.month)} \u00b7 ${formatClock24(d)}';
    final query = event.isVirtual
        ? null
        : LocationPhotoQuery(
            latitude: event.location?.latitude,
            longitude: event.location?.longitude,
            placeName: event.location?.name ?? event.placeLabel,
            detail: event.location?.detail,
          );
    final photoUrl = query == null
        ? null
        : ref.watch(locationPhotoProvider(query)).valueOrNull;

    return Container(
      decoration: Styles.cardDecoration(
        radius: 16,
        borderColor: event.isAttending
            ? Styles.borderGlow.withValues(alpha: 0.55)
            : Styles.border,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 68,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: Styles.coverFor(event.clubId),
                      ),
                    ),
                    if (photoUrl != null)
                      Image.network(
                        photoUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Styles.canvas.withValues(alpha: 0.28),
                            Styles.surface.withValues(alpha: 0.92),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      right: 8,
                      child: Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: Styles.canvas.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Styles.borderStrong),
                            ),
                            child: Icon(
                              event.sport?.icon ?? event.kind.icon,
                              size: 14,
                              color: Styles.primaryLight,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: event.isAttending
                                  ? Styles.primary
                                  : Styles.canvas.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: event.isAttending
                                    ? Styles.primaryLight
                                    : Styles.borderStrong,
                              ),
                            ),
                            child: Text(
                              event.isAttending ? 'Going' : dateTag,
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Styles.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 8, 11, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.18,
                          fontWeight: FontWeight.w800,
                          color: Styles.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        event.placeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Styles.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              event.clubName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Styles.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${event.attendeeCount}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Styles.primaryLight,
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
    );
  }
}

class _RacesTeaserBanner extends StatelessWidget {
  final int raceCount;
  final String nextRaceTitle;
  final VoidCallback onTap;

  const _RacesTeaserBanner({
    required this.raceCount,
    required this.nextRaceTitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: Styles.cardDecoration(
        radius: 16,
        highlighted: true,
        borderColor: Styles.borderGlow.withValues(alpha: 0.45),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Styles.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Styles.borderStrong),
                  ),
                  child: const Icon(
                    Icons.flag_outlined,
                    size: 20,
                    color: Styles.primaryLight,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$raceCount Official Races Open',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Styles.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Up next: $nextRaceTitle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Styles.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: Styles.primaryLight,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactRaceTile extends StatelessWidget {
  final Race race;
  final VoidCallback onTap;

  const _CompactRaceTile({required this.race, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final price = race.minPriceIdr <= 0
        ? 'Free'
        : 'Rp ${(race.minPriceIdr ~/ 1000).withThousands}K';

    return Container(
      decoration: Styles.cardDecoration(
        radius: 16,
        borderColor: race.isRegistered
            ? Styles.borderGlow.withValues(alpha: 0.55)
            : Styles.border,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(race.sport.icon, size: 16, color: Styles.primaryLight),
                    const Spacer(),
                    Text(
                      formatDate(race.startDate).split(',').first,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Styles.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  race.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: Styles.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  race.city,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Styles.textSecondary,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        race.distanceRangeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Styles.textMuted,
                        ),
                      ),
                    ),
                    Text(
                      price,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Styles.primaryLight,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyJoinedEventsCard extends StatelessWidget {
  final VoidCallback onExplore;

  const _EmptyJoinedEventsCard({required this.onExplore});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: Styles.cardDecoration(
        radius: Radii.card,
        highlighted: true,
        withGlow: false,
      ),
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
              Icons.event_available_outlined,
              color: Styles.primaryLight,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No events on your calendar',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Styles.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'RSVP to a club session to track it here.',
                  style: TextStyle(fontSize: 12, color: Styles.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onExplore,
            style: FilledButton.styleFrom(
              backgroundColor: Styles.primary,
              foregroundColor: Styles.textPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.chip),
              ),
            ),
            child: const Text(
              'Explore',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyLocalEventsCard extends StatelessWidget {
  const _EmptyLocalEventsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: Styles.cardDecoration(radius: Radii.card),
      child: const Column(
        children: [
          IconBubble(Icons.event_outlined, size: 48),
          SizedBox(height: 10),
          Text(
            'Nothing scheduled yet',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: Styles.textPrimary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Create an event or race from any club you manage.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Styles.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _RegisteredRaceStripCard extends StatelessWidget {
  final Race race;
  final double width;
  final VoidCallback onTap;

  const _RegisteredRaceStripCard({
    required this.race,
    required this.width,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bibNumber = 'STR-${(race.id.hashCode.abs() % 9000) + 1000}';

    return SizedBox(
      width: width,
      child: Container(
        decoration: Styles.cardDecoration(
          radius: 16,
          highlighted: true,
          borderColor: Styles.borderGlow.withValues(alpha: 0.55),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: Styles.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      race.sport.icon,
                      size: 22,
                      color: Styles.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Styles.primary.withValues(alpha: 0.24),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                bibNumber,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Styles.primaryLight,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                formatDate(race.startDate).split(',').first,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Styles.secondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          race.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Styles.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${race.city} \u00b7 ${race.distanceRangeLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Styles.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.confirmation_number_outlined,
                    size: 18,
                    color: Styles.primaryLight,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
