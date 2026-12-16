import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/screens/contentdetailedscreen.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/background.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('dragging the divider resizes without rebuilding the pane',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
    );
    await S.load(const Locale('en'));
    user = User.fromJson({});
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception is NetworkImageLoadException) return;
      if (details.exceptionAsString().contains('overflowed')) return;
      previous?.call(details);
    };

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
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      final divider = find.byWidgetPredicate(
        (w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn,
      );
      expect(divider, findsOneWidget);
      final pane = find.byType(Background).first;
      final widthBefore = tester.getSize(pane).width;

      var paneRebuilds = 0;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        if (element.widget is Background) paneRebuilds++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);

      for (var i = 0; i < 5; i++) {
        await tester.drag(divider, const Offset(10, 0));
        await tester.pump();
      }
      debugOnRebuildDirtyWidget = null;

      expect(tester.getSize(pane).width, greaterThan(widthBefore));
      expect(paneRebuilds, 0);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }, () => MockClient((_) async => http.Response('{}', 404)));
    FlutterError.onError = previous;
    tester.takeException();
  });
}
