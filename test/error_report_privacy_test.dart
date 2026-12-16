import 'dart:convert';

import 'package:dailyanimelist/api/credmal.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/util/error/error_reporting.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('error reports do not look up or include the username', () async {
    SharedPreferences.setMockInitialValues({});
    user = User.fromJson({});
    dotenv.loadFromString(
        envString:
            'APP_CONFIG_URL=https://config.test\nERROR_REPORT_URL=https://errors.test');

    final previousPresentError = FlutterError.presentError;
    addTearDown(() => FlutterError.presentError = previousPresentError);
    FlutterError.presentError = (_) {};

    final config = CredMal.defaultConfig
        .replaceFirst('"errorLogging": false', '"errorLogging": true');
    final requests = <http.Request>[];

    await http.runWithClient(() async {
      await ErrorReporting.reportError(StateError('boom'));
    }, () => MockClient((request) async {
          requests.add(request);
          if (request.url.host == 'config.test') {
            return http.Response(config, 200);
          }
          return http.Response('{}', 200);
        }));

    final posts = requests.where((r) => r.method == 'POST').toList();
    expect(posts, hasLength(1));
    expect(jsonDecode(posts.single.body)['currentUser'], isNull);
    expect(requests.where((r) => r.url.host.contains('myanimelist')), isEmpty);
  });
}
