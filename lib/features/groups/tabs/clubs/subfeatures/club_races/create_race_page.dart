import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/club_creation_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/club_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/race_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/race_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/clubs/subfeatures/club_creation/location_search_page.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/utils/event_date_format.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/widgets/sport_picker_sheet.dart';

class CreateRacePage extends ConsumerStatefulWidget {
  final Club club;

  const CreateRacePage({super.key, required this.club});

  static Future<void> open(BuildContext context, Club club) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(builder: (_) => CreateRacePage(club: club)),
    );
  }

  @override
  ConsumerState<CreateRacePage> createState() => _CreateRacePageState();
}

class _CreateRacePageState extends ConsumerState<CreateRacePage> {
  int _step = 0;
  bool _saving = false;

  final _titleCtrl = TextEditingController();
  final _subtitleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tierLabelCtrl = TextEditingController(text: '10K');
  final _tierKmCtrl = TextEditingController(text: '10');
  final _tierPriceCtrl = TextEditingController(text: '250000');
  final _elevationCtrl = TextEditingController(text: '120');

  late ClubSport _sport;
  DateTime _startDate = DateTime.now().add(const Duration(days: 14));
  ClubLocation? _location;
  String _terrain = 'Road';
  RaceElevationProfile _elevationProfile = RaceElevationProfile.flat;

  @override
  void initState() {
    super.initState();
    _sport = widget.club.sport.id == ClubSport.allSports.id
        ? ClubSport.byId('running')
        : widget.club.sport;
    _location = widget.club.location;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _descCtrl.dispose();
    _tierLabelCtrl.dispose();
    _tierKmCtrl.dispose();
    _tierPriceCtrl.dispose();
    _elevationCtrl.dispose();
    super.dispose();
  }

  bool get _canProceed {
    if (_step == 0) {
      return _titleCtrl.text.trim().isNotEmpty;
    }
    if (_step == 1) {
      return _location != null;
    }
    final km = double.tryParse(_tierKmCtrl.text.trim());
    return _tierLabelCtrl.text.trim().isNotEmpty &&
        km != null &&
        km > 0 &&
        _descCtrl.text.trim().isNotEmpty;
  }

  RacePriceTier _resolvePriceTier(int priceIdr) {
    if (priceIdr <= 0) return RacePriceTier.free;
    if (priceIdr <= 250000) return RacePriceTier.budget;
    if (priceIdr <= 500000) return RacePriceTier.standard;
    return RacePriceTier.premium;
  }

  Future<void> _pickSport() async {
    final picked = await showSportPickerSheet(context, selected: _sport);
    if (picked != null && mounted) {
      setState(() => _sport = picked);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _pickLocation() async {
    final picked = await LocationSearchPage.open(context);
    if (picked != null && mounted) {
      setState(() => _location = picked);
    }
  }

  Future<void> _publish() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final now = DateTime.now();
      final km = double.tryParse(_tierKmCtrl.text.trim()) ?? 10;
      final priceIdr = int.tryParse(_tierPriceCtrl.text.trim()) ?? 0;
      final elevationGain = int.tryParse(_elevationCtrl.text.trim()) ?? 0;
      final loc = _location!;
      final tierLabel = _tierLabelCtrl.text.trim();
      final tierId = tierLabel.toLowerCase().replaceAll(RegExp(r'\s+'), '_');

      final race = Race(
        id: 'race_${now.microsecondsSinceEpoch}',
        title: _titleCtrl.text.trim(),
        subtitle: _subtitleCtrl.text.trim().isEmpty
            ? 'Hosted by ${widget.club.name} in ${loc.name}'
            : _subtitleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        sport: _sport,
        organizerClubId: widget.club.id,
        organizerName: widget.club.name,
        startDate: DateTime(
          _startDate.year,
          _startDate.month,
          _startDate.day,
          5,
          30,
        ),
        city: loc.name,
        region: loc.detail,
        country: 'Indonesia',
        latitude: loc.latitude,
        longitude: loc.longitude,
        landmarkQuery: loc.name,
        distanceTiers: [
          RaceDistanceTier(
            id: tierId,
            label: tierLabel,
            distanceKm: km,
            priceIdr: priceIdr,
          ),
        ],
        terrain: _terrain,
        elevationProfile: _elevationProfile,
        elevationGainMeters: elevationGain,
        avgTemperatureCelsius: 26,
        priceTier: _resolvePriceTier(priceIdr),
        minPriceIdr: priceIdr,
        tags: [_terrain, _sport.name, if (priceIdr <= 0) 'Free'],
        registeredCount: 1,
        isRegistered: true,
        createdAt: now,
      );

      await ref.read(racesProvider.notifier).addRace(race);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Race "${race.title}" published!')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not publish race. Please try again.'),
        ),
      );
    }
  }

  InputDecoration _fieldDeco(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Styles.textSecondary),
    filled: true,
    fillColor: Styles.surface,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.field),
      borderSide: const BorderSide(color: Styles.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.field),
      borderSide: const BorderSide(color: Styles.primary),
    ),
  );

  @override
  Widget build(BuildContext context) {
    const stepTitles = [
      'Race Identity',
      'Date, Location & Terrain',
      'Category & Story',
    ];
    const terrains = ['Road', 'Trail', 'Gravel', 'Track'];

    return Scaffold(
      backgroundColor: Styles.canvas,
      appBar: AppBar(
        backgroundColor: Styles.canvas,
        foregroundColor: Styles.textPrimary,
        title: Text(
          'Create Race (${_step + 1}/3)',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 4,
                      decoration: BoxDecoration(
                        color: i <= _step
                            ? Styles.primary
                            : Styles.borderStrong,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                Text(
                  stepTitles[_step],
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Styles.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                if (_step == 0) ...[
                  TextField(
                    controller: _titleCtrl,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(color: Styles.textPrimary),
                    decoration: _fieldDeco(
                      'Race title (e.g. Jakarta Night 10K)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _subtitleCtrl,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(color: Styles.textPrimary),
                    decoration: _fieldDeco('Short tagline (optional)'),
                  ),
                  const SizedBox(height: 14),
                  Material(
                    color: Styles.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.field),
                      side: const BorderSide(color: Styles.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _pickSport,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 15,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _sport.icon,
                              size: 20,
                              color: Styles.primaryLight,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _sport.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Styles.textPrimary,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down,
                              color: Styles.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ] else if (_step == 1) ...[
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Styles.textPrimary,
                      backgroundColor: Styles.surface,
                      side: const BorderSide(color: Styles.borderStrong),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 15,
                      ),
                      alignment: Alignment.centerLeft,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.field),
                      ),
                    ),
                    icon: const Icon(
                      Icons.calendar_today,
                      size: 17,
                      color: Styles.primaryLight,
                    ),
                    label: Text('Race Date: ${formatDate(_startDate)}'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _pickLocation,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Styles.textPrimary,
                      backgroundColor: Styles.surface,
                      side: const BorderSide(color: Styles.borderStrong),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 15,
                      ),
                      alignment: Alignment.centerLeft,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.field),
                      ),
                    ),
                    icon: const Icon(
                      Icons.place_outlined,
                      size: 18,
                      color: Styles.primaryLight,
                    ),
                    label: Text(
                      _location == null
                          ? 'Pick race city / venue'
                          : _location!.name,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Terrain',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Styles.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in terrains)
                        ChoiceChip(
                          label: Text(t),
                          selected: _terrain == t,
                          showCheckmark: false,
                          selectedColor: Styles.surfaceHighlight,
                          backgroundColor: Styles.surface,
                          side: BorderSide(
                            color: _terrain == t
                                ? Styles.primary
                                : Styles.border,
                          ),
                          labelStyle: TextStyle(
                            color: _terrain == t
                                ? Styles.textPrimary
                                : Styles.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) => setState(() => _terrain = t),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Elevation Profile',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Styles.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final profile in RaceElevationProfile.values)
                        ChoiceChip(
                          label: Text(profile.name.toUpperCase()),
                          selected: _elevationProfile == profile,
                          showCheckmark: false,
                          selectedColor: Styles.surfaceHighlight,
                          backgroundColor: Styles.surface,
                          side: BorderSide(
                            color: _elevationProfile == profile
                                ? Styles.primary
                                : Styles.border,
                          ),
                          labelStyle: TextStyle(
                            color: _elevationProfile == profile
                                ? Styles.textPrimary
                                : Styles.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) =>
                              setState(() => _elevationProfile = profile),
                        ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _tierLabelCtrl,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(color: Styles.textPrimary),
                          decoration: _fieldDeco('Category (e.g. 10K)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _tierKmCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(color: Styles.textPrimary),
                          decoration: _fieldDeco('Distance (km)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _tierPriceCtrl,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Styles.textPrimary),
                          decoration: _fieldDeco('Entry fee IDR (0 = Free)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _elevationCtrl,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Styles.textPrimary),
                          decoration: _fieldDeco('Elevation gain (m)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _descCtrl,
                    maxLines: 5,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(color: Styles.textPrimary),
                    decoration: _fieldDeco(
                      'Describe the race course, hydration, and finisher perks...',
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: const BoxDecoration(
              color: Styles.canvas,
              border: Border(top: BorderSide(color: Styles.divider)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  if (_step > 0) ...[
                    OutlinedButton(
                      onPressed: _saving ? null : () => setState(() => _step--),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Styles.textPrimary,
                        side: const BorderSide(color: Styles.borderStrong),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                      ),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: (!_canProceed || _saving)
                            ? null
                            : () {
                                if (_step < 2) {
                                  setState(() => _step++);
                                } else {
                                  _publish();
                                }
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: Styles.primary,
                          disabledBackgroundColor: Styles.surfaceHighlight,
                          foregroundColor: Styles.textPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(Radii.button),
                          ),
                        ),
                        child: Text(
                          _saving
                              ? 'Publishing...'
                              : (_step < 2 ? 'Next' : 'Publish Race'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
