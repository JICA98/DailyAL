import 'package:dailyanimelist/api/auth/authresp.dart';
import 'package:dailyanimelist/enums.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/pages/userpage.dart';
import 'package:dailyanimelist/screens/generalsearchscreen.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/util/app_scroll_behavior.dart';
import 'package:dailyanimelist/util/streamutils.dart';
import 'package:dailyanimelist/widgets/listsortfilter.dart';
import 'package:dailyanimelist/widgets/user/contentbuilder.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _json(Iterable<String> items) =>
    '{"data": [${items.join(',')}], "paging": {}}';

String _item(int id, String title) => '''
  {"node": {"id": $id, "title": "$title",
            "main_picture": {"medium": "https://x.test/$id.jpg", "large": "https://x.test/$id.jpg"}},
   "list_status": {"status": "watching", "score": 5, "num_episodes_watched": 1}}''';

/// One more entry than a page of the list holds.
const _count = 301;

String _title(int index) => index == _count - 1 ? 'Ranma 1/2' : 'Show $index';

Future<void> _runUserPage(
  WidgetTester tester, {
  required SortOrder order,
  required http.Response Function(Uri url) list,
  required Future<void> Function() body,
}) async {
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
  await SortFilterDisplay(
    sort: SortOption(name: 'Updated At', value: 'list_updated_at', order: order),
    displayOption: const DisplayOption(
      displayType: DisplayType.list_vert,
      displaySubType: DisplaySubType.comfortable,
    ),
    filterOutputs: const {},
    category: 'anime',
  ).toCache(UserContentBuilder.serviceName, 'anime-@me');
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception is NetworkImageLoadException) return;
    if (details.exceptionAsString().contains('overflowed')) return;
    previous?.call(details);
  };
  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
      scrollBehavior: const AppScrollBehavior(),
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.delegate.supportedLocales,
      home: const Scaffold(
          body: UserPage(initialStatus: 'watching', category: 'anime')),
    ));
    await _settle(tester);
    await body();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }, () => MockClient((request) async {
        final url = request.url.toString();
        if (url.contains('animelist') || url.contains('mangalist')) {
          return list(request.url);
        }
        if (url.contains('/users/@me')) {
          return http.Response('{"id": 1, "name": "me"}', 200);
        }
        return http.Response('{}', 404);
      }));
  FlutterError.onError = previous;
  tester.takeException();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _search(WidgetTester tester, String text) async {
  final list = find.byType(UserContentBuilder).hitTestable().first;
  await tester
      .tap(find.descendant(of: list, matching: find.byIcon(Icons.search)));
  await _settle(tester);
  await tester.enterText(
      find.descendant(of: list, matching: find.byType(TextFormField)), text);
  await _settle(tester);
}

void main() {
  // MAL cannot sort in this order, so the app gets the whole list at once and
  // sorts it itself.
  testWidgets('a search in a list that was loaded as a whole ends',
      (tester) async {
    var requests = 0;
    await _runUserPage(
      tester,
      order: SortOrder.Ascending,
      list: (_) {
        requests++;
        return http.Response(
            _json([for (var i = 0; i < _count; i++) _item(i + 1, _title(i))]),
            200);
      },
      body: () async {
        final before = requests;
        expect(before, greaterThan(0));

        await _search(tester, 'Ranma');
        expect(find.text('Ranma 1/2'), findsOneWidget);
        expect(requests, before, reason: 'the whole list is already there');
      },
    );
  });

  testWidgets('a page MAL fails to deliver can be loaded again',
      (tester) async {
    var fails = true;
    await _runUserPage(
      tester,
      order: SortOrder.Descending,
      list: (url) {
        final offset = int.parse(url.queryParameters['offset'] ?? '0');
        if (offset > 0 && fails) return http.Response('{}', 500);
        return http.Response(
            _json([
              for (var i = offset; i < offset + 300 && i < _count; i++)
                _item(i + 1, _title(i)),
            ]),
            200);
      },
      body: () async {
        await _search(tester, 'Ranma');
        expect(find.text('Ranma 1/2'), findsNothing);
        final retry = find.byKey(const ValueKey('retry_remaining_pages'));
        expect(retry, findsOneWidget);

        fails = false;
        await tester.tap(retry);
        await _settle(tester);
        expect(find.text('Ranma 1/2'), findsOneWidget);
      },
    );
  });
}
