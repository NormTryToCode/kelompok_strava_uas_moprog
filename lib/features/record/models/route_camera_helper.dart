import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Computes safe bounds, viewport padding, and CameraFit for route polylines.
class RouteCameraHelper {
  RouteCameraHelper._();

  static const double defaultMaxRouteZoom = 18.5;
  static const double singlePointMaxZoom = 17.5;
  static const double defaultMinZoom = 4.0;
  static const double minHalfSpanDegrees = 0.00018;

  /// Builds non-degenerate [LatLngBounds] around [points] even for 1-point or tiny paths.
  static LatLngBounds computeSafeBounds(List<LatLng> points) {
    assert(points.isNotEmpty);
    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;

    for (final p in points.skip(1)) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }

    const minSpan = minHalfSpanDegrees * 2;
    if (maxLat - minLat < minSpan) {
      final midLat = (minLat + maxLat) / 2;
      minLat = midLat - minHalfSpanDegrees;
      maxLat = midLat + minHalfSpanDegrees;
    }
    if (maxLng - minLng < minSpan) {
      final midLng = (minLng + maxLng) / 2;
      minLng = midLng - minHalfSpanDegrees;
      maxLng = midLng + minHalfSpanDegrees;
    }

    return LatLngBounds(LatLng(minLat, minLng), LatLng(maxLat, maxLng));
  }

  /// Computes padding that frames the route inside the unobstructed map area above sheets.
  static EdgeInsets computeVisiblePadding({
    required double screenHeight,
    required double topInset,
    required double bottomCoveredFraction,
    double horizontal = 32,
    double topBarHeight = 68,
  }) {
    final top = topInset + topBarHeight;
    final desiredBottom = screenHeight * bottomCoveredFraction + 16;
    final maxBottom = (screenHeight - top - 80.0).clamp(0.0, screenHeight);
    final bottom = desiredBottom.clamp(0.0, maxBottom);
    return EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom);
  }

  /// Returns a [CameraFit] zooming up to [maxZoom] to frame [points] with [padding].
  static CameraFit buildCameraFit({
    required List<LatLng> points,
    required EdgeInsets padding,
    double maxZoom = defaultMaxRouteZoom,
    double minZoom = defaultMinZoom,
  }) {
    return CameraFit.bounds(
      bounds: computeSafeBounds(points),
      padding: padding,
      maxZoom: maxZoom,
      minZoom: minZoom,
    );
  }
}
