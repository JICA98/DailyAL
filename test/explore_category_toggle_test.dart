import 'package:dailyanimelist/widgets/custombutton.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/pages/explorepage.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('tapping the selected Manga chip keeps manga selected',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
    );
    await S.load(const Locale('en'));
    user = User.fromJson({});

    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [S.delegate],
        supportedLocales: S.delegate.supportedLocales,
        home: const Scaffold(body: ExplorePage()),
      ));
      await tester.pump(const Duration(seconds: 1));
      tester.takeException();

      await tester.tap(find.widgetWithText(BorderButton, 'Manga'));
      await tester.pump(const Duration(seconds: 1));
      tester.takeException();
      expect(find.widgetWithText(ShadowButton, 'Manga'), findsOneWidget);

      await tester.tap(find.widgetWithText(ShadowButton, 'Manga'));
      await tester.pump(const Duration(seconds: 1));
      tester.takeException();

      expect(find.widgetWithText(ShadowButton, 'Manga'), findsOneWidget);
    }, () => MockClient((_) async => http.Response('{}', 404)));
  });
}
