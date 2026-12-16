import 'dart:convert';

import 'package:dailyanimelist/api/malconnect.dart';
import 'package:dailyanimelist/cache/cachemanager.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _url = 'https://api.myanimelist.net/v2/anime/1';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CacheManager.pref = null;
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(envString: 'MAL_CLIENT_ID=test');
    user = User.fromJson({});
  });

  test('a forced refresh updates what later cached reads return', () async {
    var version = 0;
    final client = MockClient((_) async {
      version++;
      return http.Response(jsonEncode({'version': version}), 200);
    });

    Future<dynamic> read({required bool fromCache}) => http.runWithClient(
          () => MalConnect.getContent(_url, fromCache: fromCache),
          () => client,
        );

    final first = await read(fromCache: true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final refreshed = await read(fromCache: false);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final afterRefresh = await read(fromCache: true);

    expect(first['version'], 1);
    expect(refreshed['version'], 2);
    expect(afterRefresh['version'], 2);
  });

  test('cached reads do not hit the network again', () async {
    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      return http.Response(jsonEncode({'version': requests}), 200);
    });

    Future<dynamic> read() => http.runWithClient(
          () => MalConnect.getContent(_url, fromCache: true),
          () => client,
        );

    await read();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await read();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(requests, 1);
  });
}
