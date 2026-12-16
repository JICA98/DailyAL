import 'package:dailyanimelist/cache/cachemanager.dart';
import 'package:dailyanimelist/enums.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/pages/homepage.dart';
import 'package:dailyanimelist/user/hompagepref.dart';
import 'package:dailyanimelist/user/prefvalue.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('a failed home section shows an error and can be retried',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    CacheManager.pref = await SharedPreferences.getInstance();
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
    );
    await S.load(const Locale('en'));
    user = User.fromJson({});

    var rankingRequests = 0;
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [S.delegate],
        supportedLocales: S.delegate.supportedLocales,
        home: Scaffold(
          body: ListView(children: [
            ContentHomeWidget(
              refKey: 'top',
              apiPref: HomePageApiPref.fromValues(
                contentType: HomePageType.top_anime,
                value: PrefValue(
                  title: 'Top anime',
                  rankingType: RankingType.ALL,
                ),
              ),
            ),
          ]),
        ),
      ));
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 200));
      }

      expect(rankingRequests, greaterThan(0));
      expect(find.byType(Shimmer), findsNothing,
          reason: 'a failed section must not animate forever');
      expect(find.text(S.current.Error_Loading_Content), findsOneWidget);

      final requestsBeforeRetry = rankingRequests;
      await tester.tap(find.text(S.current.refresh));
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(rankingRequests, greaterThan(requestsBeforeRetry));

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }, () => MockClient((request) async {
          if (request.url.path.contains('ranking')) rankingRequests++;
          return http.Response('Service Unavailable', 503);
        }));
    tester.takeException();
  });
}
