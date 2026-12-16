import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/pages/explorepage.dart';
import 'package:dailyanimelist/pages/homepage.dart';
import 'package:dailyanimelist/pages/userpage.dart';
import 'package:dailyanimelist/screens/user_profile.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/homeappbar.dart';
import 'package:dailyanimelist/widgets/user/signinpage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ignore: invalid_use_of_protected_member
bool _userHasListeners() => user.hasListeners;

Future<void> _expectNoListenerLeft(
  WidgetTester tester,
  Widget Function() build,
) async {
  final hadListeners = _userHasListeners();
  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(body: build()),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    tester.takeException();

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
    tester.takeException();
  }, () => MockClient((_) async => http.Response('{}', 404)));

  expect(_userHasListeners(), hadListeners);
}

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

  testWidgets('AppBarHome removes its user listener', (tester) async {
    await _expectNoListenerLeft(tester, () => const AppBarHome());
  });

  testWidgets('SigninWidget removes its user listener', (tester) async {
    await _expectNoListenerLeft(tester, () => const SigninWidget());
  });

  testWidgets('HomePage removes its user listener', (tester) async {
    await _expectNoListenerLeft(tester, () => const HomePage());
  });

  testWidgets('ExplorePage removes its user listener', (tester) async {
    await _expectNoListenerLeft(tester, () => const ExplorePage());
  });

  testWidgets('UserPage removes its user listener', (tester) async {
    await _expectNoListenerLeft(
      tester,
      () => const UserPage(username: 'someone', isSelf: false),
    );
  });

  testWidgets('UserProfilePage does not add a user listener on dispose',
      (tester) async {
    await _expectNoListenerLeft(
      tester,
      () => const UserProfilePage(isSelf: false, username: 'someone'),
    );
  });
}
