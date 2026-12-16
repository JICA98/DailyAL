import 'dart:async';
import 'dart:convert';

import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/pages/side_bar.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/avatarwidget.dart';
import 'package:dailyanimelist/widgets/bottomnavbar.dart';
import 'package:dailyanimelist/widgets/rail_profile_icon.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
    );
    await S.load(const Locale('en'));
    user = User.fromJson({});
  });

  testWidgets('the rail profile icon falls back to an avatar when loading fails',
      (tester) async {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception is NetworkImageLoadException) return;
      previous?.call(details);
    };
    final completer = Completer<UserProf?>();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RailProfileIcon(future: completer.future, onTap: () {}),
      ),
    ));
    completer.completeError(Exception('offline'));
    await tester.pump();
    FlutterError.onError = previous;
    tester.takeException();

    expect(find.text(S.current.Error_Loading_Content), findsNothing);
    expect(find.byType(AvatarWidget), findsOneWidget);
  });

  testWidgets('the phone profile tab shows an avatar when loading fails',
      (tester) async {
    user = User.fromJson({'auth_status': AuthStatus.AUTHENTICATED.index});
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception is NetworkImageLoadException) return;
      previous?.call(details);
    };
    await tester.runAsync(() => http.runWithClient(() async {
          await tester.pumpWidget(MaterialApp(
            home: Scaffold(bottomNavigationBar: BottomNavBar()),
          ));
          for (var i = 0; i < 10; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 30));
            await tester.pump(const Duration(milliseconds: 30));
          }
        }, () => MockClient((_) async => http.Response('oops', 500))));
    FlutterError.onError = previous;
    tester.takeException();

    expect(find.text(S.current.Error_Loading_Content), findsNothing);
    expect(find.byType(AvatarWidget), findsOneWidget);
  });

  test('the profile is requested again after the first request failed',
      () async {
    var calls = 0;
    await http.runWithClient(() async {
      final service = UserProfService.i;
      await expectLater(service.userProf, throwsA(anything));
      final profile = await service.userProf;
      expect(profile?.name, 'tester');
    }, () {
      return MockClient((request) async {
        if (request.url.path == '/v2/users/@me') {
          calls++;
          if (calls == 1) return http.Response('oops', 500);
          return http.Response(
            jsonEncode({'id': 7, 'name': 'tester'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 404);
      });
    });
    expect(calls, greaterThanOrEqualTo(2));
  });
}
