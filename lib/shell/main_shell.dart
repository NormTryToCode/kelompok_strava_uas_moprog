import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/groups_page.dart';
import 'package:kelompok_strava_uas_moprog/features/home/home_page.dart';
import 'package:kelompok_strava_uas_moprog/features/map/map_page.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/overview/providers/profile_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/profile_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/record_page.dart';
import 'package:kelompok_strava_uas_moprog/shared/widgets/app_footer.dart';
import 'package:kelompok_strava_uas_moprog/shell/user_data_hydrator.dart';

class MainTabNotifier extends Notifier<int> {
  static const int _maxHistory = 20;
  final List<int> _history = <int>[];

  @override
  int build() => 0;

  bool get hasHistory => _history.isNotEmpty;

  void setTab(int index) {
    if (index == state) return;
    _history.add(state);
    if (_history.length > _maxHistory) {
      _history.removeAt(0);
    }
    state = index;
  }

  bool goBack() {
    if (_history.isNotEmpty) {
      state = _history.removeLast();
      return true;
    }
    if (state != 0) {
      state = 0;
      return true;
    }
    return false;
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
    final tabNotifier = ref.read(mainTabProvider.notifier);
    final profileScreen = ref.watch(
      profileNavigationProvider.select((s) => s.activeScreen),
    );
    final isInProfileSubScreen =
        currentIndex == 4 && profileScreen != ProfileSubScreen.overview;
    final canPopApp =
        currentIndex == 0 && !tabNotifier.hasHistory && !isInProfileSubScreen;

    return PopScope(
      canPop: canPopApp,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || isInProfileSubScreen) return;
        tabNotifier.goBack();
      },
      child: Scaffold(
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
          onTap: (i) => tabNotifier.setTab(i),
        ),
      ),
    );
  }
}
