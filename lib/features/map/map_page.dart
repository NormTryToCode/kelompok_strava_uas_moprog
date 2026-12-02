import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kelompok_strava_uas_moprog/features/map/widgets/user_location_marker.dart';
import 'package:kelompok_strava_uas_moprog/features/map/widgets/my_location_button.dart';
import 'package:kelompok_strava_uas_moprog/features/map/models/place_spot.dart';
import 'package:kelompok_strava_uas_moprog/features/map/repositories/spot_repository.dart';
import 'package:kelompok_strava_uas_moprog/features/map/widgets/spot_marker.dart';
import 'package:kelompok_strava_uas_moprog/features/map/widgets/spot_card.dart';
import 'package:kelompok_strava_uas_moprog/features/map/widgets/spot_filter_bar.dart';
import 'package:kelompok_strava_uas_moprog/features/map/repositories/overpass_spot_service.dart';
import 'package:kelompok_strava_uas_moprog/features/map/repositories/spot_cache.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/club_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/event_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/club_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/event_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/map/widgets/map_layer_toggles.dart';
import 'package:kelompok_strava_uas_moprog/features/map/widgets/place_marker.dart';
import 'package:kelompok_strava_uas_moprog/features/map/utils/spot_ranking.dart';

import 'dart:async';

import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final _mapController = MapController();
  LatLng? _userPosition;
  StreamSubscription<Position>? _positionSub;
  bool _follow = true;

  List<PlaceSpot> _snapshot = [];
  List<PlaceSpot> _remote = [];
  final _cache = SpotCache();
  static const _refreshDistanceMeters = 5000.0;
  static const _cacheMaxAge = Duration(days: 30);

  // data API (lebih baru) diutamakan, snapshot selalu ikut sebagai cadangan
  SpotType? _filter;
  bool _showClubs = true;
  bool _showEvents = true;
  final _spotService = OverpassSpotService();
  bool _isFetchingNearby = false;
  LatLng? _lastNearbyCenter;
  DateTime? _lastNearbyFailureAt;
  static const _retryCooldown = Duration(seconds: 30);

  void _showPlaceSheet({
    required String kind,
    required String title,
    required String subtitle,
    required LatLng point,
  }) {
    final user = _userPosition;
    final meters = user == null
        ? null
        : const Distance().as(LengthUnit.Meter, user, point);

    String eta(double kmPerHour) =>
        '${(meters! / 1000 / kmPerHour * 60).round()} mnt';

    showModalBottomSheet(
      context: context,
      backgroundColor: Styles.canvas,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kind,
              style: const TextStyle(color: Styles.accent, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (subtitle.isNotEmpty)
              Text(subtitle, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            if (meters == null)
              const Text(
                'Menunggu lokasi...',
                style: TextStyle(color: Colors.white70),
              )
            else ...[
              Text(
                'Jarak lurus ${(meters / 1000).toStringAsFixed(1)} km',
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 4),
              Text(
                'Perkiraan: jalan ${eta(5)}, lari ${eta(10)}, sepeda ${eta(15)}',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _groupMarkers() {
    return Consumer(
      builder: (context, ref, _) {
        final clubs = _showClubs
            ? (ref.watch(clubsProvider).valueOrNull ?? const <Club>[])
            : const <Club>[];
        final events = _showEvents
            ? (ref.watch(eventsProvider).valueOrNull ?? const <Event>[])
            : const <Event>[];

        final markers = <Marker>[];
        for (final c in clubs) {
          final loc = c.location;
          if (loc?.latitude == null || loc?.longitude == null) continue;
          final point = LatLng(loc!.latitude!, loc.longitude!);
          markers.add(
            Marker(
              point: point,
              width: 36,
              height: 36,
              child: GestureDetector(
                onTap: () => _showPlaceSheet(
                  kind: 'Club',
                  title: c.name,
                  subtitle: loc.name,
                  point: point,
                ),
                child: const PlaceMarker(
                  icon: Icons.groups,
                  color: Colors.teal,
                ),
              ),
            ),
          );
        }
        for (final e in events) {
          final loc = e.location;
          if (loc?.latitude == null || loc?.longitude == null) continue;
          final point = LatLng(loc!.latitude!, loc.longitude!);
          markers.add(
            Marker(
              point: point,
              width: 36,
              height: 36,
              child: GestureDetector(
                onTap: () => _showPlaceSheet(
                  kind: 'Event',
                  title: e.name,
                  subtitle: loc.name,
                  point: point,
                ),
                child: const PlaceMarker(
                  icon: Icons.event,
                  color: Colors.deepOrange,
                ),
              ),
            ),
          );
        }
        return MarkerLayer(markers: markers);
      },
    );
  }

  Future<void> _loadNearby(LatLng center) async {
    if (_isFetchingNearby) return;
    if (_lastNearbyCenter != null &&
        const Distance().as(LengthUnit.Meter, _lastNearbyCenter!, center) <
            _refreshDistanceMeters) {
      return;
    }
    if (_lastNearbyFailureAt != null &&
        DateTime.now().difference(_lastNearbyFailureAt!) < _retryCooldown) {
      return;
    }
    _isFetchingNearby = true;

    try {
      final cached = await _cache.load();
      final cacheUsable =
          cached != null &&
          DateTime.now().difference(cached.savedAt) < _cacheMaxAge &&
          const Distance().as(LengthUnit.Meter, cached.center, center) <
              _refreshDistanceMeters;

      if (cacheUsable) {
        debugPrint('Overpass: using cache (${cached.spots.length} spots)');
        _lastNearbyCenter = cached.center;
        if (!mounted) return;
        setState(() => _remote = cached.spots);
        return; // area masih tercakup, tidak memanggil API
      }

      try {
        debugPrint('Overpass: fetching near $center');
        final nearby = await _spotService.fetchNearby(center);
        debugPrint('Overpass: got ${nearby.length} spots');
        _lastNearbyCenter = center;
        _lastNearbyFailureAt = null;
        if (nearby.isEmpty) return;
        await _cache.save(center, nearby);
        if (!mounted) return;
        setState(() => _remote = nearby);
      } catch (e) {
        debugPrint('Overpass FAILED: $e');
        _lastNearbyFailureAt = DateTime.now();
        // cache lama yang basi tetap lebih baik daripada kosong
        if (cached != null && mounted && _remote.isEmpty) {
          setState(() => _remote = cached.spots);
        }
      }
    } finally {
      _isFetchingNearby = false;
    }
  }

  void _focusSpot(PlaceSpot spot) {
    setState(() => _follow = false);
    _mapController.move(spot.position, 16);
  }

  @override
  void initState() {
    super.initState();
    _loadSpots();
  }

  Future<void> _loadSpots() async {
    try {
      final spots = await SpotRepository.instance.getSpots();

      if (!mounted) return;

      setState(() => _snapshot = spots);
    } catch (error) {
      debugPrint('Snapshot load failed: $error');

      if (mounted) {
        _showMessage('Gagal memuat data snapshot peta');
      }
    }
  }

  Future<bool> _ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      _showMessage('Aktifkan GPS dulu');
      return false;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      _showMessage('Izin lokasi ditolak');
      return false;
    }
    return true;
  }

  Future<void> _startTracking() async {
    if (_positionSub != null) return;
    if (!await _ensurePermission()) return;

    _positionSub =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 2,
          ),
        ).listen(
          (pos) {
            if (!mounted) return;
            final latLng = LatLng(pos.latitude, pos.longitude);
            setState(() => _userPosition = latLng);
            _loadNearby(latLng);
            if (_follow) {
              _mapController.move(latLng, _mapController.camera.zoom);
            }
          },
          onError: (e) {
            _positionSub?.cancel();
            _positionSub = null;
            _showMessage('Gagal ambil lokasi: $e');
          },
        );
  }

  void _recenter() {
    if (_userPosition == null) {
      _startTracking();
      return;
    }
    setState(() => _follow = true);
    _mapController.move(_userPosition!, 16);
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spots = pickVisibleSpots(
      mergeSpots(_remote, _snapshot),
      filter: _filter,
      user: _userPosition,
    );
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: LatLng(-6.2088, 106.8456),
            initialZoom: 14,
            onMapReady: _startTracking,
            onPositionChanged: (camera, hasGesture) {
              if (hasGesture && _follow) setState(() => _follow = false);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.kelompok_strava_uas_moprog',
              maxNativeZoom: 19,
            ),
            MarkerLayer(
              markers: [
                for (final s in spots)
                  Marker(
                    point: s.position,
                    width: 36,
                    height: 36,
                    child: GestureDetector(
                      onTap: () => _showPlaceSheet(
                        kind: s.type == SpotType.run
                            ? 'Spot Lari'
                            : 'Spot Sepeda',
                        title: s.name,
                        subtitle: '',
                        point: s.position,
                      ),
                      child: SpotMarker(type: s.type),
                    ),
                  ),
              ],
            ),
            _groupMarkers(),
            if (_userPosition != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _userPosition!,
                    width: 48,
                    height: 48,
                    child: const UserLocationMarker(),
                  ),
                ],
              ),
          ],
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: SpotFilterBar(
            selected: _filter,
            onChanged: (type) => setState(() => _filter = type),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 16,
          child: SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: spots.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) => SizedBox(
                width: 220,
                child: SpotCard(
                  spot: spots[i],
                  distanceMeters: distanceMeters(_userPosition, spots[i]),
                  onTap: () => _focusSpot(spots[i]),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 116,
          child: MyLocationButton(following: _follow, onPressed: _recenter),
        ),
        Positioned(
          top: 56,
          left: 12,
          child: MapLayerToggles(
            showClubs: _showClubs,
            showEvents: _showEvents,
            onClubsChanged: (v) => setState(() => _showClubs = v),
            onEventsChanged: (v) => setState(() => _showEvents = v),
          ),
        ),
        const Positioned(
          left: 12,
          bottom: 108,
          child: Text(
            '© OpenStreetMap contributors',
            style: TextStyle(fontSize: 10, color: Colors.black54),
          ),
        ),
      ],
    );
  }
}
