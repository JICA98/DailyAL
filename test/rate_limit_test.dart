import 'package:dailyanimelist/api/jikahelper.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _character = '{"data":[{"mal_id":1,"name":"Spike","images":{}}]}';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dotenv.testLoad(fileInput: 'MAL_CLIENT_ID=test');
    user = User.fromJson({});
  });

  test('a 429 is retried once after Retry-After and then succeeds', () async {
    var calls = 0;
    late final result;
    await http.runWithClient(() async {
      result = await JikanHelper.jikanSearch('spike',
          category: 'characters', filters: {});
    }, () => MockClient((request) async {
          calls++;
          if (calls == 1) {
            return http.Response('', 429, headers: {'retry-after': '0'});
          }
          return http.Response(_character, 200);
        }));

    expect(calls, 2);
    expect(result.data, hasLength(1));
  });

  test('a second 429 gives up with an empty result', () async {
    var calls = 0;
    late final result;
    await http.runWithClient(() async {
      result = await JikanHelper.jikanSearch('spike',
          category: 'characters', filters: {});
    }, () => MockClient((request) async {
          calls++;
          return http.Response('', 429, headers: {'retry-after': '0'});
        }));

    expect(calls, 2);
    expect(result.data, anyOf(isNull, isEmpty));
  });

  test('a failed search is not written to the cache', () async {
    final prefs = await SharedPreferences.getInstance();
    await http.runWithClient(() async {
      await JikanHelper.jikanSearch('spike',
          category: 'characters', filters: {});
    }, () => MockClient((request) async => http.Response('', 500)));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(prefs.getKeys().where((k) => k.contains('jikan-search')), isEmpty);
  });
}
