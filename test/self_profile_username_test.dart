import 'dart:convert';

import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/pages/userpop.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the own profile waits for the user name before loading its tabs',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
    );
    await S.load(const Locale('en'));
    user = User.fromJson({});

    final urls = <String>[];
    await tester.runAsync(() => http.runWithClient(() async {
          await tester.pumpWidget(MaterialApp(
            localizationsDelegates: const [S.delegate],
            supportedLocales: S.delegate.supportedLocales,
            home: const UserPopSlideOpenPage(isSelf: true, isFullScreen: true),
          ));
          for (var i = 0; i < 20; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            await tester.pump(const Duration(milliseconds: 50));
          }
        }, () {
          return MockClient((request) async {
            urls.add(request.url.toString());
            if (request.url.path == '/v2/users/@me') {
              return http.Response(
                jsonEncode({'id': 7, 'name': 'tester'}),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return http.Response('{}', 404);
          });
        }));
    tester.takeException();

    expect(urls.where((u) => u.contains('users//')), isEmpty);
    expect(urls.any((u) => u.contains('users/tester/')), isTrue);
  });
}
