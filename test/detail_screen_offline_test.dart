import 'dart:io';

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

Future<void> _letRetriesFinish(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(seconds: 5));
  }
}

void main() {
  testWidgets('an offline detail page shows an error with a working retry',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
    );
    await S.load(const Locale('en'));
    user = User.fromJson({});

    var detailRequests = 0;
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
      await _letRetriesFinish(tester);

      expect(tester.takeException(), isNull);
      expect(find.text(S.current.Error_Loading_Content), findsWidgets);
      expect(detailRequests, greaterThan(0));

      final requestsBeforeRetry = detailRequests;
      await tester.tap(find.text(S.current.refresh).first);
      await _letRetriesFinish(tester);

      expect(tester.takeException(), isNull);
      expect(detailRequests, greaterThan(requestsBeforeRetry));
    }, () {
      return MockClient((request) async {
        if (request.url.host == 'api.myanimelist.net' &&
            request.url.path == '/v2/anime/1') {
          detailRequests++;
        }
        throw const SocketException('offline');
      });
    });
  });
}
