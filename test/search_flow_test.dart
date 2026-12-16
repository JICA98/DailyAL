import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/screens/generalsearchscreen.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/util/streamutils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _page(String title) => '''
<html><body>
<article>
  <div class="list">
    <div class="picSurround">
      <a href="https://myanimelist.net/anime/20/x"><img data-src="https://cdn.myanimelist.net/images/anime/1/1.jpg"/></a>
    </div>
    <div class="information"><a href="https://myanimelist.net/anime/20/x">$title</a></div>
  </div>
</article>
</body></html>
''';

Future<void> _pumpFor(WidgetTester tester, int seconds) async {
  for (var i = 0; i < seconds; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
  tester.takeException();
}

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField).first, query);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
    );
    await S.load(const Locale('en'));
    user = User.fromJson({});
    await StreamUtils.i.init();
  });

  testWidgets('results of an older, slower search do not replace newer ones',
      (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [S.delegate],
        supportedLocales: S.delegate.supportedLocales,
        home: const GeneralSearchScreen(autoFocus: false),
      ));
      await _pumpFor(tester, 1);

      await _search(tester, 'naruto');
      await _pumpFor(tester, 1);
      await _search(tester, 'bleach');
      await _pumpFor(tester, 15);
    }, () {
      return MockClient((request) async {
        if (request.url.host == 'myanimelist.net' &&
            request.url.path.contains('search/all')) {
          final query = request.url.queryParameters['q']!;
          if (query == 'naruto') {
            await Future<void>.delayed(const Duration(seconds: 8));
          }
          return http.Response(_page('Result for $query'), 200);
        }
        return http.Response('{}', 404);
      });
    });

    expect(find.text('Result for bleach'), findsWidgets);
    expect(find.text('Result for naruto'), findsNothing);
  }, timeout: const Timeout(Duration(seconds: 60)));
}
