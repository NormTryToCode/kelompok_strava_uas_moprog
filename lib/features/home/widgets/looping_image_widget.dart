import 'dart:async';
import 'package:flutter/material.dart';

class LoopingImageWidget extends StatefulWidget {
  const LoopingImageWidget({super.key});

  @override
  State<LoopingImageWidget> createState() =>
      _LoopingImageWidgetState();
}

class _LoopingImageWidgetState extends State<LoopingImageWidget> {
  final List<String> images = [
    'asset/images/rn1.webp',
    'asset/images/rn2.webp',
    'asset/images/rn3.webp',
  ];

  int currentIndex = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();

    timer = Timer.periodic(const Duration(seconds: 2), (timer) {
      setState(() {
        currentIndex = (currentIndex + 1) % images.length;
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: Image.asset(
        images[currentIndex],
        key: ValueKey(currentIndex),
        width: 350,
        height: 150,
        fit: BoxFit.cover,
      ),
    );
  }
}

