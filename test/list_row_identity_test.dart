import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/screens/generalsearchscreen.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/customfuture.dart';
import 'package:dailyanimelist/widgets/user/contentlistwidget.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

BaseNode _node(String status) => BaseNode(
      content: AnimeDetailed(id: 1, title: 'Naruto'),
      myListStatus: MyAnimeListStatus(status: status, numEpisodesWatched: 3),
    );

void main() {
  testWidgets('a parent rebuild keeps list rows and passes on a new status',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
    );
    await S.load(const Locale('en'));
    user = User.fromJson({});

    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception is NetworkImageLoadException) return;
      if (details.exceptionAsString().contains('overflowed')) return;
      previous?.call(details);
    };

    var node = _node('watching');
    late StateSetter rebuild;
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [S.delegate],
        supportedLocales: S.delegate.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(builder: (context, setState) {
            rebuild = setState;
            return buildBaseNodePageItem(
              'anime',
              PageItem<BaseNode>([node]),
              0,
              DisplayType.list_vert,
              gridAxisCount: 1,
              gridHeight: 200,
            );
          }),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      final row = find.byType(ContentAllWidget);
      final stateBefore = tester.state(row);

      rebuild(() {});
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.state(row), same(stateBefore),
          reason: 'the row was rebuilt from scratch');

      rebuild(() => node = _node('completed'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.state(row), same(stateBefore));
      expect((tester.state(row) as dynamic).myListStatus.status, 'completed');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }, () => MockClient((_) async => http.Response('{}', 404)));
    FlutterError.onError = previous;
    tester.takeException();
  });
}
