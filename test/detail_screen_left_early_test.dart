import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/screens/contentdetailedscreen.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('late detail results after leaving the page are ignored',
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
        home: ContentDetailedScreen(
          category: 'anime',
          id: 1,
          node: Node(id: 1, title: 'Naruto'),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 100));

      final state = tester.state(find.byType(ContentDetailedScreen)) as dynamic;
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));

      state.contentDetailed = AnimeDetailed(id: 1, title: 'Naruto');

      expect(() => state.updateVisibleSections(), returnsNormally);
    }, () => MockClient((_) async => http.Response('{}', 404)));
    tester.takeException();
  });
}
