import 'dart:async';

import 'package:dailyanimelist/api/malconnect.dart';
import 'package:dailyanimelist/cache/dubinfomanager.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

MockClient _silentServer() =>
    MockClient((_) => Completer<http.Response>().future);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: 'MAL_CLIENT_ID=test');
    user = User.fromJson({});
  });

  test('dub info loading gives up when the server never answers', () {
    fakeAsync((async) {
      var done = false;
      http.runWithClient(
        () => DubInfoManager()
            .ensureLoaded(force: true)
            .then((_) => done = true),
        _silentServer,
      );
      async.elapse(const Duration(seconds: 60));
      expect(done, isTrue);
    });
  });

  test('getContent without retries gives up when the server never answers',
      () {
    fakeAsync((async) {
      var done = false;
      http.runWithClient(
        () => MalConnect.getContent(
          'https://api.myanimelist.net/v2/anime',
          fromCache: false,
          retryOnFail: false,
        ).then((_) => done = true),
        _silentServer,
      );
      async.elapse(const Duration(seconds: 60));
      expect(done, isTrue);
    });
  });
}
