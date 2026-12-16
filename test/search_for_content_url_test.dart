import 'package:dailyanimelist/api/malapi.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Uri> _requestedUri({List<String>? fields}) async {
  late Uri requested;
  await http.runWithClient(
    () => MalApi.searchForContent('naruto', fields: fields),
    () => MockClient((request) async {
      requested = request.url;
      return http.Response('{}', 200);
    }),
  );
  return requested;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(envString: 'MAL_CLIENT_ID=test');
    user = User.fromJson({});
  });

  test('sends offset and fields as separate parameters by default', () async {
    final uri = await _requestedUri();

    expect(uri.queryParameters['q'], 'naruto');
    expect(uri.queryParameters['limit'], '100');
    expect(uri.queryParameters['offset'], '0');
    expect(uri.queryParameters['fields'], startsWith('id,title'));
  });

  test('sends the requested fields', () async {
    final uri = await _requestedUri(fields: ['num_episodes', 'mean']);

    expect(uri.queryParameters['offset'], '0');
    expect(uri.queryParameters['fields'], 'num_episodes,mean');
  });
}
