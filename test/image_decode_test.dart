import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/util/image_decode.dart';
import 'package:dailyanimelist/widgets/home/animecard.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<int?> _cardDecodeWidth(WidgetTester tester, double dpr) async {
  SharedPreferences.setMockInitialValues({});
  await S.load(const Locale('en'));
  user = User.fromJson({});
  tester.view.physicalSize = Size(600, 800) * dpr;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);

  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception is NetworkImageLoadException) return;
    previous?.call(details);
  };
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: const [S.delegate],
    supportedLocales: S.delegate.supportedLocales,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: AnimeGridCard(
          node: Node(
            id: 1,
            title: 'Naruto',
            mainPicture: Picture(
              large: 'https://x.test/large.jpg',
              medium: 'https://x.test/medium.jpg',
            ),
          ),
          width: 140,
        ),
      ),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 100));
  final image = tester.widget<CachedNetworkImage>(
    find.byType(CachedNetworkImage).first,
  );
  FlutterError.onError = previous;
  tester.takeException();
  return image.memCacheWidth;
}

void main() {
  group('decodeWidthFor', () {
    Future<int?> decode(
      WidgetTester tester, {
      double? width,
      double? height,
      double dpr = 1,
    }) async {
      int? result;
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          result = decodeWidthFor(context, width: width, height: height);
          return const SizedBox();
        }),
      ));
      return result;
    }

    testWidgets('rounds up to a 64 px step', (tester) async {
      expect(await decode(tester, width: 120), 128);
      expect(await decode(tester, width: 130), 192);
    });

    testWidgets('uses the height when the box is tall and narrow',
        (tester) async {
      expect(await decode(tester, width: 120, height: 220), 192);
    });

    testWidgets('scales with the device pixel ratio and is capped',
        (tester) async {
      expect(await decode(tester, width: 140, dpr: 2), 320);
      expect(await decode(tester, width: 3000), 2048);
    });

    testWidgets('has no limit when the size is unknown', (tester) async {
      expect(await decode(tester), isNull);
      expect(await decode(tester, width: double.infinity), isNull);
    });
  });

  group('anime card', () {
    testWidgets('decodes its cover near the size it is shown at',
        (tester) async {
      expect(await _cardDecodeWidth(tester, 1), 192);
    });

    testWidgets('decodes more on a dense screen', (tester) async {
      expect(await _cardDecodeWidth(tester, 2), 320);
    });
  });
}
