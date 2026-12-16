import 'dart:convert';

import 'package:dailyanimelist/api/maluser.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dal_commons/commons.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

AnimeDetailed _anime() => AnimeDetailed(id: 1, title: 'Naruto', numEpisodes: 12);

Future<List<http.Request>> _update(dynamic content, int watched) async {
  final puts = <http.Request>[];
  await http.runWithClient(() async {
    try {
      await MalUser.updateEpisodeCount(content, episodes: watched, add: 1);
    } catch (_) {
      // toasts need a mounted UI; only the requests matter here
    }
  }, () {
    return MockClient((request) async {
      if (request.method == 'PUT') puts.add(request);
      return http.Response(
        jsonEncode({'status': 'watching', 'num_episodes_watched': watched + 1}),
        200,
      );
    });
  });
  return puts;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(envString: 'MAL_CLIENT_ID=test');
    user = User.fromJson({});
  });

  group('an anime passed directly', () {
    test('cannot go past the last episode', () async {
      expect(await _update(_anime(), 12), isEmpty);
    });

    test('is marked completed on the last episode', () async {
      final puts = await _update(_anime(), 11);
      expect(puts.single.bodyFields['status'], 'completed');
    });
  });

  group('an anime wrapped in a list row', () {
    test('cannot go past the last episode', () async {
      expect(await _update(BaseNode(content: _anime()), 12), isEmpty);
    });

    test('is marked completed on the last episode', () async {
      final puts = await _update(BaseNode(content: _anime()), 11);
      expect(puts.single.bodyFields['status'], 'completed');
    });
  });
}
