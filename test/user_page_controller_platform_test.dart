import 'package:dailyanimelist/api/auth/authresp.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/pages/userpage.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/util/streamutils.dart';
import 'package:dailyanimelist/widgets/user/contentbuilder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ScrollController?> _tabListController(
  WidgetTester tester,
  ScrollController parent,
) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  dotenv.loadFromString(
    envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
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
  StreamUtils.i.init();
  tester.view.physicalSize = const Size(1000, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception is NetworkImageLoadException) return;
    previous?.call(details);
  };
  ScrollController? controller;
  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(
        body: UserPage(username: 'someone', isSelf: false, controller: parent),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    controller =
        tester.widget<UserContentBuilder>(find.byType(UserContentBuilder).first)
            .controller;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }, () => MockClient((_) async => http.Response('{}', 404)));
  FlutterError.onError = previous;
  tester.takeException();
  return controller;
}

void main() {
  testWidgets('on Android the tab lists keep the parent controller',
      variant: TargetPlatformVariant.only(TargetPlatform.android),
      (tester) async {
    final parent = ScrollController();
    addTearDown(parent.dispose);

    expect(await _tabListController(tester, parent), same(parent));
  });

  testWidgets('on Linux the tab lists do not share the parent controller',
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
      (tester) async {
    final parent = ScrollController();
    addTearDown(parent.dispose);

    expect(await _tabListController(tester, parent), isNull);
  });
}
