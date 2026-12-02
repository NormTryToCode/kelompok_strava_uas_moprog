import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/search/tabs/qr_code_tab.dart';

void main() {
  testWidgets('menampilkan kode QR serta tombol Share dan Copy Link', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') return null;
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: QrCodeTab(username: 'angga')),
      ),
    );

    expect(find.byKey(const Key('qr-code')), findsOneWidget);
    expect(find.text('Your QR code'), findsOneWidget);
    expect(find.text('@angga'), findsOneWidget);
    expect(find.text('Share Link'), findsOneWidget);
    expect(find.text('Copy Link'), findsOneWidget);

    await tester.tap(find.text('Copy Link'));
    await tester.pump();

    expect(find.text('Profile invite link copied'), findsOneWidget);
  });
}