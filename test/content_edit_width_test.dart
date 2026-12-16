import 'dart:math';

import 'package:dailyanimelist/api/auth/authresp.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/user/contenteditwidget.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _Panel = ({Size size, Rect rect, Card card});

ColorScheme _scheme(Brightness brightness) => ColorScheme.fromSeed(
      seedColor: Colors.brown,
      brightness: brightness,
    );

double _contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return (max(first, second) + 0.05) / (min(first, second) + 0.05);
}

Future<_Panel> _pumpPanel(
  WidgetTester tester,
  double windowWidth, {
  Brightness brightness = Brightness.light,
  bool centerWhenWide = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  dotenv.loadFromString(
    envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
  );
  await S.load(const Locale('en'));
  user = User.fromJson({});
  user.status = AuthStatus.AUTHENTICATED;
  user.authResponse = AuthResponse(
    accessToken: 'token',
    tokenType: 'Bearer',
    expiresIn: 100000,
    createdTime: DateTime.now(),
  );
  tester.view.physicalSize = Size(windowWidth, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception is NetworkImageLoadException) return;
    // Test fonts are wider than the real ones, so rows can overflow here.
    if (details.exceptionAsString().contains('overflowed')) return;
    previous?.call(details);
  };

  late Size size;
  late Rect rect;
  late Card card;
  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(colorScheme: _scheme(brightness), useMaterial3: true),
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(
        body: ContentEditWidget(
          category: 'anime',
          isCacheRefreshed: true,
          centerWhenWide: centerWhenWide,
          contentDetailed: AnimeDetailed.fromJson({
            'id': 1,
            'title': 'Babylon',
            'num_episodes': 12,
            'my_list_status': {
              'status': 'watching',
              'score': 0,
              'num_episodes_watched': 3,
            },
          }),
        ),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final panel = find.byKey(const Key('content_edit_panel'));
    size = tester.getSize(panel);
    rect = tester.getRect(panel);
    card = tester.widget<Card>(
      find.descendant(of: panel, matching: find.byType(Card)).first,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }, () => MockClient((_) async => http.Response('{}', 404)));

  FlutterError.onError = previous;
  expect(tester.takeException(), isNull);
  return (size: size, rect: rect, card: card);
}

void main() {
  testWidgets('the edit panel is capped on a wide window', (tester) async {
    final panel = await _pumpPanel(tester, 1400);

    expect(panel.size.width, lessThanOrEqualTo(760));
  });

  testWidgets('the edit panel still fills a narrow window', (tester) async {
    final panel = await _pumpPanel(tester, 400);

    expect(panel.size.width, 400);
  });

  testWidgets('a phone-sized window keeps the original card look',
      (tester) async {
    final panel = await _pumpPanel(tester, 400);

    expect(panel.card.elevation, 4);
    expect(panel.card.shape, isNull);
    expect(panel.card.color, isNull);
  });

  group('vertical position', () {
    const windowHeight = 900.0;

    testWidgets('a wide window centers the panel when asked', (tester) async {
      final panel = await _pumpPanel(tester, 1400, centerWhenWide: true);

      expect(panel.rect.height, lessThan(windowHeight * 0.8));
      expect(panel.rect.center.dy, closeTo(windowHeight / 2, 20));
    });

    testWidgets('a wide window keeps the bottom by default', (tester) async {
      final panel = await _pumpPanel(tester, 1400);

      expect(panel.rect.bottom, greaterThan(windowHeight - 20));
    });

    testWidgets('a phone-sized window stays at the bottom', (tester) async {
      final panel = await _pumpPanel(tester, 400, centerWhenWide: true);

      expect(panel.rect.bottom, greaterThan(windowHeight - 20));
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('the edit panel has a clear border and shadow in $brightness',
        (tester) async {
      final panel = await _pumpPanel(tester, 1400, brightness: brightness);

      final shape = panel.card.shape;
      expect(shape, isA<RoundedRectangleBorder>());
      final side = (shape as RoundedRectangleBorder).side;
      expect(side.style, BorderStyle.solid);
      expect(side.width, greaterThanOrEqualTo(2));
      expect(panel.card.elevation, greaterThanOrEqualTo(16));

      final scheme = _scheme(brightness);
      if (brightness == Brightness.light) {
        final alpha = panel.card.shadowColor!.a;
        expect(alpha, inInclusiveRange(0.2, 0.6),
            reason: 'a light page needs a soft shadow, not a solid black one');
      }
      expect(side.color, scheme.primary);
      expect(_contrast(side.color, panel.card.color!), greaterThanOrEqualTo(4.5));
      expect(_contrast(side.color, scheme.surface), greaterThanOrEqualTo(4.5));
    });
  }
}
