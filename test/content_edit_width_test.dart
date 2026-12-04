import 'package:dailyanimelist/api/auth/authresp.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/user/contenteditwidget.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Size> _panelSize(WidgetTester tester, double windowWidth) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  dotenv.testLoad(
    fileInput: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
  );
  await S.load(const Locale('en'));
  user = User.fromJson({});
  user.status = AuthStatus.AUTHENTICATED;
  user.authResponse = AuthResponse(
    accessToken: 'token',
    tokenType: 'Bearer',
    expiresIn: 100000,
    createdTime: DateTime.now(),
  );
  tester.view.physicalSize = Size(windowWidth, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception is NetworkImageLoadException) return;
    // Test fonts are wider than the real ones, so rows can overflow here.
    if (details.exceptionAsString().contains('overflowed')) return;
    previous?.call(details);
  };

  late Size size;
  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(
        body: ContentEditWidget(
          category: 'anime',
          isCacheRefreshed: true,
          contentDetailed: AnimeDetailed.fromJson({
            'id': 1,
            'title': 'Babylon',
            'num_episodes': 12,
            'my_list_status': {
              'status': 'watching',
              'score': 0,
              'num_episodes_watched': 3,
            },
          }),
        ),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    size = tester.getSize(find.byKey(const Key('content_edit_panel')));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }, () => MockClient((_) async => http.Response('{}', 404)));

  FlutterError.onError = previous;
  expect(tester.takeException(), isNull);
  return size;
}

void main() {
  testWidgets('the edit panel is capped on a wide window', (tester) async {
    final size = await _panelSize(tester, 1400);

    expect(size.width, lessThanOrEqualTo(760));
  });

  testWidgets('the edit panel still fills a narrow window', (tester) async {
    final size = await _panelSize(tester, 400);

    expect(size.width, 400);
  });
}
