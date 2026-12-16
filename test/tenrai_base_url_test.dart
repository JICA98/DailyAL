import 'package:dailyanimelist/api/external_api.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dal_commons/commons.dart' as commons;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: 'MAL_CLIENT_ID=test');
    user = User.fromJson({});
  });

  test('anime videos and genre search go to Tenrai', () async {
    final urls = <Uri>[];
    await http.runWithClient(() async {
      await ExternalApi.getAnimeVideos(1).catchError((_) => null);
      await ExternalApi.search('', category: 'anime', filters: {});
    }, () => MockClient((request) async {
          urls.add(request.url);
          return http.Response('{"data":[]}', 200);
        }));

    expect(urls, isNotEmpty);
    expect(urls.map((u) => u.host).toSet(), {'api.tenrai.org'});
    expect(urls.every((u) => u.path.startsWith('/v1/')), isTrue);
  });

  test('the in-process handler uses the same host', () {
    expect(commons.Constants.externalApiUrl, 'https://api.tenrai.org/v1/');
  });
}
