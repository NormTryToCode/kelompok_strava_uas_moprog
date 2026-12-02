import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';

/// Compact custom-painted GPS route polyline preview for exported share templates.
class ShareRouteMiniMap extends StatelessWidget {
  final List<TrackPoint> routePoints;
  final double height;

  const ShareRouteMiniMap({
    super.key,
    required this.routePoints,
    this.height = 110,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Styles.canvas.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(Radii.field),
        border: Border.all(color: Styles.borderStrong),
      ),
      child: routePoints.length >= 2
          ? CustomPaint(
              key: const Key('share_route_mini_paint'),
              painter: _ShareRoutePainter(routePoints),
            )
          : const Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.route_rounded,
                    color: Styles.primaryLight,
                    size: 18,
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Outdoor Activity',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Styles.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _ShareRoutePainter extends CustomPainter {
  final List<TrackPoint> points;

  _ShareRoutePainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || size.width <= 0 || size.height <= 0) return;

    var minLat = points.first.lat;
    var maxLat = points.first.lat;
    var minLng = points.first.lng;
    var maxLng = points.first.lng;

    for (final p in points) {
      if (p.lat < minLat) minLat = p.lat;
      if (p.lat > maxLat) maxLat = p.lat;
      if (p.lng < minLng) minLng = p.lng;
      if (p.lng > maxLng) maxLng = p.lng;
    }

    final spanLng = math.max(1e-6, maxLng - minLng);
    final spanLat = math.max(1e-6, maxLat - minLat);
    const pad = 8.0;
    final drawW = math.max(1.0, size.width - pad * 2);
    final drawH = math.max(1.0, size.height - pad * 2);
    final scale = math.min(drawW / spanLng, drawH / spanLat);
    final offsetX = pad + (drawW - spanLng * scale) / 2.0;
    final offsetY = pad + (drawH - spanLat * scale) / 2.0;

    Offset toCanvas(TrackPoint p) {
      final x = offsetX + (p.lng - minLng) * scale;
      final y = offsetY + (maxLat - p.lat) * scale;
      return Offset(x, y);
    }

    final path = Path();
    final first = toCanvas(points.first);
    path.moveTo(first.dx, first.dy);
    for (var i = 1; i < points.length; i++) {
      final pt = toCanvas(points[i]);
      path.lineTo(pt.dx, pt.dy);
    }

    final glowPaint = Paint()
      ..color = Styles.primary.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final linePaint = Paint()
      ..color = Styles.primaryLight
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, linePaint);

    final last = toCanvas(points.last);
    canvas.drawCircle(first, 4.5, Paint()..color = Styles.success);
    canvas.drawCircle(last, 4.5, Paint()..color = Styles.danger);
  }

  @override
  bool shouldRepaint(covariant _ShareRoutePainter oldDelegate) {
    return oldDelegate.points.length != points.length;
  }
}
