import 'dart:convert';

import 'package:dailyanimelist/api/auth/auth.dart';
import 'package:dailyanimelist/api/auth/authresp.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'MAL_CLIENT_ID=test\nMAL_CLIENT_SECRET=secret',
    );
    user = User.fromJson({});
    user.status = AuthStatus.AUTHENTICATED;
    user.authResponse = AuthResponse(
      accessToken: 'old-access',
      refreshToken: 'old-refresh',
      tokenType: 'Bearer',
      expiresIn: 1,
      createdTime: DateTime(2020),
    );
  });

  test('a rejected refresh keeps the stored login intact', () async {
    await http.runWithClient(
      () => MalAuth.refreshToken(),
      () => MockClient((_) async => http.Response(
            jsonEncode({'error': 'invalid_grant'}),
            400,
          )),
    );

    expect(user.authResponse?.accessToken, 'old-access');
    expect(user.authResponse?.refreshToken, 'old-refresh');
  });

  test('a successful refresh replaces the tokens', () async {
    await http.runWithClient(
      () => MalAuth.refreshToken(),
      () => MockClient((_) async => http.Response(
            jsonEncode({
              'access_token': 'new-access',
              'refresh_token': 'new-refresh',
              'token_type': 'Bearer',
              'expires_in': 3600,
            }),
            200,
          )),
    );

    expect(user.authResponse?.accessToken, 'new-access');
    expect(user.authResponse?.refreshToken, 'new-refresh');
  });

  test('concurrent refreshes send a single request', () async {
    var requests = 0;
    await http.runWithClient(
      () => Future.wait([MalAuth.refreshToken(), MalAuth.refreshToken()]),
      () => MockClient((_) async {
        requests++;
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return http.Response(
          jsonEncode({
            'access_token': 'new-access',
            'refresh_token': 'new-refresh',
            'token_type': 'Bearer',
            'expires_in': 3600,
          }),
          200,
        );
      }),
    );

    expect(requests, 1);
  });
}
