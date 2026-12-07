import 'package:cached_network_image/cached_network_image.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/user/user_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _profile = '''
<html><body>
<h5>Anime (1)</h5>
<div id="anime_favorites"><ul class="fav-slide">
  <li class="btn-fav" title="Cowboy Bebop">
    <a href="https://myanimelist.net/anime/1/Cowboy_Bebop">
      <span class="title fs10">Cowboy Bebop</span>
      <span class="users">TV&middot;1998</span>
    </a>
  </li>
</ul></div>
<h5>Character (1)</h5>
<div id="character_favorites"><ul class="fav-slide">
  <li class="btn-fav" title="Spiegel, Spike">
    <a href="/character/1/Spike_Spiegel">
      <span class="title fs10">Spiegel, Spike</span>
      <span class="users">Cowboy Bebop</span>
    </a>
  </li>
</ul></div>
</body></html>''';

void main() {
  testWidgets('the favorites tab shows what the profile page lists',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.testLoad(
      fileInput: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
    );
    await S.load(const Locale('en'));
    user = User.fromJson({});
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception is NetworkImageLoadException) return;
      if (details.exception.toString().contains('overflowed')) return;
      previous?.call(details);
    };
    final requested = <String>[];
    await tester.runAsync(() => http.runWithClient(() async {
          await tester.pumpWidget(MaterialApp(
            navigatorKey: MyApp.navigatorKey,
            localizationsDelegates: const [S.delegate],
            supportedLocales: S.delegate.supportedLocales,
            home: Scaffold(body: UserHeader().favoritesWidget('tester')),
          ));
          for (var i = 0; i < 20; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 40));
            await tester.pump(const Duration(milliseconds: 40));
          }
        }, () {
          return MockClient((request) async {
            requested.add(request.url.toString());
            if (request.url.host == 'myanimelist.net' &&
                request.url.path == '/profile/tester') {
              return http.Response(_profile, 200);
            }
            return http.Response('{}', 404);
          });
        }));

    FlutterError.onError = previous;
    tester.takeException();

    expect(requested.any((u) => u.contains('/profile/tester')), isTrue);
    expect(requested.where((u) => u.contains('tenrai')), isEmpty);
    expect(find.text('Cowboy Bebop'), findsWidgets);
    expect(find.text('Spiegel, Spike'), findsWidgets);
  });
}
