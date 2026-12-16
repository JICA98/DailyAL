import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dailyanimelist/constant.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/screens/contentdetailedscreen.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _html = '''
<ul><li><a href="/anime/59088/Tokyo_Revengers">
  <img src="https://cdn.test/a.jpg" alt=""></a></li></ul>
<img src="https://cdn.test/plain.jpg" alt="">''';

void main() {
  testWidgets('an image inside a link opens the linked page, not the zoom',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
    );
    await S.load(const Locale('en'));
    user = User.fromJson({});
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => Directory.systemTemp.path);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception is NetworkImageLoadException) return;
      if (details.exception.toString().contains('Invalid statusCode')) return;
      previous?.call(details);
    };
    await tester.runAsync(() => http.runWithClient(() async {
          await tester.pumpWidget(MaterialApp(
            navigatorKey: MyApp.navigatorKey,
            localizationsDelegates: const [S.delegate],
            supportedLocales: S.delegate.supportedLocales,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: HtmlW(data: _html, useImageRenderer: true),
              ),
            ),
          ));
          await tester.pump(const Duration(milliseconds: 100));
          final tap = tester
              .widget<GestureDetector>(find
                  .ancestor(
                    of: find.byType(CachedNetworkImage).first,
                    matching: find.byType(GestureDetector),
                  )
                  .first)
              .onTap!;
          tap();
          for (var i = 0; i < 10; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 30));
            await tester.pump(const Duration(milliseconds: 30));
          }
        }, () => MockClient((_) async => http.Response('{}', 404))));
    FlutterError.onError = previous;
    tester.takeException();

    expect(find.byType(ContentDetailedScreen), findsOneWidget);
  });
}
