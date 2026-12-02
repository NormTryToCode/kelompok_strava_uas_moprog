import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/shared/widgets/app_footer.dart';
import 'package:kelompok_strava_uas_moprog/shell/main_shell.dart';

void main() {
  testWidgets('AppFooter renders all 5 tabs and reports tapped index', (tester) async {
    int? tappedIndex;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: AppFooter(
            currentIndex: 0,
            onTap: (i) => tappedIndex = i,
          ),
        ),
      ),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Maps'), findsOneWidget);
    expect(find.text('Record'), findsOneWidget);
    expect(find.text('Groups'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);

    await tester.tap(find.text('Maps'));
    expect(tappedIndex, 1);

    await tester.tap(find.text('Groups'));
    expect(tappedIndex, 3);
  });

  test('MainTabNotifier tracks tab history and navigates back', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(mainTabProvider.notifier);
    expect(container.read(mainTabProvider), 0);
    expect(notifier.hasHistory, isFalse);

    notifier.setTab(1);
    notifier.setTab(3);
    expect(container.read(mainTabProvider), 3);
    expect(notifier.hasHistory, isTrue);

    expect(notifier.goBack(), isTrue);
    expect(container.read(mainTabProvider), 1);

    expect(notifier.goBack(), isTrue);
    expect(container.read(mainTabProvider), 0);
    expect(notifier.goBack(), isFalse);
  });
}
