import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/pages/explorepage.dart';
import 'package:dailyanimelist/pages/homepage.dart';
import 'package:dailyanimelist/pages/settings/homepagesettings.dart';
import 'package:dailyanimelist/pages/side_bar.dart';
import 'package:dailyanimelist/pages/userpage.dart';
import 'package:dailyanimelist/pages/userpop.dart';
import 'package:dailyanimelist/screens/contentdetailedscreen.dart';
import 'package:dailyanimelist/screens/generalsearchscreen.dart';
import 'package:dailyanimelist/screens/user_profile.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/forum/boardwidget.dart';
import 'package:dailyanimelist/widgets/home/anime_calendar.dart';
import 'package:dailyanimelist/widgets/homeappbar.dart';
import 'package:dailyanimelist/widgets/search/contentswitch.dart';
import 'package:dailyanimelist/widgets/search/filtermodal.dart';
import 'package:dailyanimelist/widgets/user/contenteditwidget.dart';
import 'package:dailyanimelist/widgets/user/signinpage.dart';
import 'package:dailyanimelist/widgets/user/weeklyanime.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'leak_settings.dart';

Future<void> _pumpAndRemove(
  WidgetTester tester,
  Widget Function() build,
) async {
  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(body: build()),
    ));
    await tester.pump(const Duration(seconds: 1));
    tester.takeException();

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    tester.takeException();
  }, () => MockClient((_) async => http.Response('{}', 404)));
}

void _screenTest(String name, Widget Function() build) {
  testWidgets(
    '$name disposes what it creates',
    experimentalLeakTesting: appLeaks,
    (tester) => _pumpAndRemove(tester, build),
  );
}

Future<void> _pumpEditWidgetAndReset(WidgetTester tester) async {
  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(
        body: ContentEditWidget(
          category: 'anime',
          contentDetailed: AnimeDetailed(id: 1, title: 'Naruto'),
        ),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    tester.takeException();

    (tester.state(find.byType(ContentEditWidget)) as dynamic).reset();
    await tester.pump(const Duration(seconds: 1));
    tester.takeException();

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    tester.takeException();
  }, () => MockClient((_) async => http.Response('{}', 404)));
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

  _screenTest('AppBarHome', () => const AppBarHome());
  _screenTest('SigninWidget', () => const SigninWidget());
  _screenTest('HomePage', () => const HomePage());
  _screenTest('ExplorePage', () => const ExplorePage());
  _screenTest(
    'UserPage',
    () => const UserPage(username: 'someone', isSelf: false),
  );
  _screenTest(
    'UserProfilePage',
    () => const UserProfilePage(isSelf: false, username: 'someone'),
  );
  _screenTest('GeneralSearchScreen', () => const GeneralSearchScreen());
  _screenTest('AppSideBar', () => const AppSideBar());
  _screenTest(
    'UserPopSlideOpenPage',
    () => const UserPopSlideOpenPage(isSelf: false, username: 'someone'),
  );
  _screenTest('WeeklySchedulePage', () => const WeeklySchedulePage());
  _screenTest(
    'ContentSwticher',
    () => const ContentSwticher(children: [Text('a'), Text('b')]),
  );
  _screenTest('HomePageSettings', () => const HomePageSettings());
  _screenTest('HomePageEditPreference', () => const HomePageEditPreference());
  _screenTest('AnimeCalendarWidget', () => const AnimeCalendarWidget());
  _screenTest('BoardWidget', () => BoardWidget(forum: Forum()));
  testWidgets(
    'ContentEditWidget disposes what it creates when reset',
    experimentalLeakTesting: appLeaks,
    _pumpEditWidgetAndReset,
  );
  _screenTest(
    'TextFormFilter',
    () => TextFormFilter(option: FilterOption(fieldName: 'q')),
  );
  _screenTest(
    'ContentDetailedScreen',
    () => ContentDetailedScreen(
      category: 'anime',
      id: 1,
      node: Node(id: 1, title: 'Naruto'),
    ),
  );
}
