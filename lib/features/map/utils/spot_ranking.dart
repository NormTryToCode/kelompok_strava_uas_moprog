import 'package:latlong2/latlong.dart';
import 'package:kelompok_strava_uas_moprog/features/map/models/place_spot.dart';

const _distance = Distance();

List<PlaceSpot> mergeSpots(List<PlaceSpot> primary, List<PlaceSpot> secondary) {
  final seen = <String>{};
  return [...primary, ...secondary]
      .where((s) => seen.add('${s.type.name}:${s.name}'))
      .toList();
}

double? distanceMeters(LatLng? from, PlaceSpot spot) =>
    from == null ? null : _distance.as(LengthUnit.Meter, from, spot.position);

List<PlaceSpot> pickVisibleSpots(
  List<PlaceSpot> all, {
  SpotType? filter,
  LatLng? user,
}) {
  final spots = all.where((s) => filter == null || s.type == filter).toList();

  int byDistance(PlaceSpot a, PlaceSpot b) =>
      (distanceMeters(user, a) ?? 0).compareTo(distanceMeters(user, b) ?? 0);

  if (user != null) spots.sort(byDistance);
  if (filter != null) return spots.take(15).toList();

  final mixed = [
    ...spots.where((s) => s.type == SpotType.run).take(10),
    ...spots.where((s) => s.type == SpotType.bike).take(5),
  ];
  if (user != null) mixed.sort(byDistance);
  return mixed;
}