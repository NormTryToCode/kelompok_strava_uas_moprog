import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/club_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/search/club_detail_page.dart';
import 'package:kelompok_strava_uas_moprog/features/search/models/club.dart';
import 'package:kelompok_strava_uas_moprog/features/search/models/club_filter.dart';
import 'package:kelompok_strava_uas_moprog/features/search/search_clubs_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/search/widgets/club_tile.dart';
import 'package:kelompok_strava_uas_moprog/features/search/widgets/clubs_result_bar.dart';
import 'package:kelompok_strava_uas_moprog/features/search/widgets/filter_option_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/search/widgets/filter_pill.dart';
import 'package:kelompok_strava_uas_moprog/features/search/widgets/search_field.dart';

class SearchClubsTab extends ConsumerStatefulWidget {
  final List<SearchClub>? clubs;

  const SearchClubsTab({super.key, this.clubs});

  @override
  ConsumerState<SearchClubsTab> createState() => _SearchClubsTabState();
}

class _SearchClubsTabState extends ConsumerState<SearchClubsTab> {
  final TextEditingController _searchController = TextEditingController();
  ClubFilter _filter = const ClubFilter();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _pickCity(List<SearchClub> allClubs) {
    showFilterSheet<String>(
      context: context,
      title: 'Location',
      allLabel: 'All locations',
      options: citiesOf(allClubs),
      labelOf: (city) => city,
      selected: _filter.city,
      onSelected: (city) => setState(() => _filter = _filter.withCity(city)),
    );
  }

  void _pickSport() {
    showFilterSheet<SportType>(
      context: context,
      title: 'Sport type',
      allLabel: 'All sports',
      options: SportType.values,
      labelOf: (sport) => sport.label,
      selected: _filter.sport,
      onSelected: (sport) => setState(() => _filter = _filter.withSport(sport)),
    );
  }

  void _openDetail(SearchClub club) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => SearchClubDetailPage(club: club)));
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() => _filter = const ClubFilter());
  }

  Future<void> _refreshClubs() async {
    ref.invalidate(clubsProvider);
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }

  @override
  Widget build(BuildContext context) {
    final watchedClubs = ref.watch(searchClubsProvider);
    final allClubs = widget.clubs ?? watchedClubs;
    final visible = _filter.apply(allClubs);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SearchField(
          hintText: 'Find clubs...',
          controller: _searchController,
          onChanged: (value) =>
              setState(() => _filter = _filter.withQuery(value)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(
            spacing: 12,
            children: [
              FilterPill(
                label: _filter.city ?? 'Location',
                icon: Icons.location_on_outlined,
                isActive: _filter.city != null,
                onTap: () => _pickCity(allClubs),
              ),
              FilterPill(
                label: _filter.sport?.label ?? 'Sport type',
                isActive: _filter.sport != null,
                onTap: _pickSport,
              ),
            ],
          ),
        ),
        ClubsResultBar(
          count: visible.length,
          isFiltered: _filter.isActive,
          onClear: _clearFilters,
        ),
        Expanded(
          child: RefreshIndicator(
            color: Styles.primary,
            backgroundColor: Styles.surface,
            onRefresh: _refreshClubs,
            child: visible.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 120),
                      _EmptyState(
                        isFiltered: _filter.isActive,
                        onReset: _clearFilters,
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: visible.length,
                    itemBuilder: (_, i) {
                      final club = visible[i];
                      return ClubTile(
                        club: club,
                        onTap: () => _openDetail(club),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool isFiltered;
  final VoidCallback onReset;

  const _EmptyState({
    required this.isFiltered,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'No clubs found',
            style: TextStyle(color: Styles.primaryLight, fontSize: 18),
          ),
          if (isFiltered) ...[
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: onReset,
              style: OutlinedButton.styleFrom(
                foregroundColor: Styles.primaryLight,
                side: const BorderSide(color: Styles.borderStrong),
                shape: const StadiumBorder(),
              ),
              child: const Text('Reset filters'),
            ),
          ],
        ],
      ),
    );
  }
}