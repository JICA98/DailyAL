import 'package:dailyanimelist/api/auth/authresp.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/pages/userpage.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/util/app_scroll_behavior.dart';
import 'package:dailyanimelist/util/streamutils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _list = () {
  const statuses = ['watching', 'completed', 'on_hold', 'dropped'];
  final items = List.generate(
    60,
    (i) => '''
  {"node": {"id": ${i + 1}, "title": "Show ${i + 1}",
            "main_picture": {"medium": "https://x.test/$i.jpg", "large": "https://x.test/$i.jpg"}},
   "list_status": {"status": "${statuses[i % statuses.length]}", "score": ${i % 11}, "num_episodes_watched": $i}}''',
  );
  return '{"data": [${items.join(',')}], "paging": {}}';
}();

Future<List<String>> _dragUserPage(
  WidgetTester tester,
  Widget Function() page,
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
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final errors = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception is NetworkImageLoadException) return;
    errors.add(details.exceptionAsString());
  };

  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
      scrollBehavior: const AppScrollBehavior(),
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(body: page()),
    ));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 4; i++) {
      await tester.drag(
        find.byType(Scrollable).first,
        const Offset(0, -300),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }, () => MockClient((request) async {
        final url = request.url.toString();
        if (url.contains('animelist') || url.contains('mangalist')) {
          return http.Response(_list, 200);
        }
        if (url.contains('/users/@me')) {
          return http.Response('{"id": 1, "name": "me"}', 200);
        }
        return http.Response('{}', 404);
      }));

  FlutterError.onError = previous;
  tester.takeException();
  return errors;
}

bool _sharedController(String message) =>
    message.contains('attached to more than one ScrollPosition');

void main() {
  testWidgets('scrolling your own profile raises no scrollbar errors',
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
      (tester) async {
    final errors = await _dragUserPage(tester, () => const UserPage());

    expect(errors.where(_sharedController), isEmpty, reason: '$errors');
  });

  testWidgets('scrolling another user raises no scrollbar errors',
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
      (tester) async {
    final parent = ScrollController();
    addTearDown(parent.dispose);

    final errors = await _dragUserPage(
      tester,
      () => UserPage(username: 'someone', isSelf: false, controller: parent),
    );

    expect(errors.where(_sharedController), isEmpty, reason: '$errors');
  });
}
