import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/groups_page.dart';
import 'package:kelompok_strava_uas_moprog/features/home/home_page.dart';
import 'package:kelompok_strava_uas_moprog/features/map/map_page.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/profile_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/record_page.dart';
import 'package:kelompok_strava_uas_moprog/shared/widgets/app_footer.dart';
import 'package:kelompok_strava_uas_moprog/shell/user_data_hydrator.dart';

class MainTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) {
    state = index;
  }
}

final mainTabProvider = NotifierProvider<MainTabNotifier, int>(
  MainTabNotifier.new,
);

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      unawaited(ref.read(userDataHydratorProvider)());
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(mainTabProvider);

    return Scaffold(
      backgroundColor: Styles.canvas,
      body: SafeArea(
        child: IndexedStack(
          index: currentIndex,
          children: [
            const HomePage(),
            const MapPage(),
            const Record(),
            const GroupsPage(),
            ProfilePage(isActiveTab: currentIndex == 4),
          ],
        ),
      ),
      bottomNavigationBar: AppFooter(
        currentIndex: currentIndex,
        onTap: (i) => ref.read(mainTabProvider.notifier).setTab(i),
      ),
    );
  }
}
