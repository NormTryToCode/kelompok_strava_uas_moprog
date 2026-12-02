import 'package:flutter/material.dart';

class PlaceMarker extends StatelessWidget {
  final IconData icon;
  final Color color;

  const PlaceMarker({super.key, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Icon(icon, color: Colors.white, size: 18),
    );
  }
}
