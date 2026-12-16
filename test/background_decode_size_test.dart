import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/background.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pump(WidgetTester tester, Widget Function(BuildContext) build,
    {required Size size, double dpr = 1}) async {
  tester.view.physicalSize = size * dpr;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Builder(builder: (context) => build(context)),
  ));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    user = User.fromJson({});
    user.pref.showBg = true;
  });

  testWidgets('a bundled background is decoded at a screen-sized width',
      (tester) async {
    await _pump(
      tester,
      (c) => Background(
        context: c,
        url: 'assets/images/summer.jpg',
        isNetworkImage: false,
      ),
      size: const Size(1000, 700),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<ResizeImage>());
    expect((image.image as ResizeImage).width, 1024);
  });

  testWidgets('the decode width is capped on large high-density screens',
      (tester) async {
    await _pump(
      tester,
      (c) => Background(
        context: c,
        url: 'assets/images/summer.jpg',
        isNetworkImage: false,
      ),
      size: const Size(1920, 1080),
      dpr: 2,
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as ResizeImage).width, 2048);
  });

  testWidgets('a local file background is decoded at a screen-sized width',
      (tester) async {
    final file = File('${Directory.systemTemp.path}/bg_test_image.jpg')
      ..writeAsBytesSync(File('assets/images/summer.jpg').readAsBytesSync());
    addTearDown(file.deleteSync);

    await _pump(
      tester,
      (c) => Background(context: c, url: file.path, showLocalFile: true),
      size: const Size(1000, 700),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as ResizeImage).width, 1024);
  });

  testWidgets('a network background limits its cached size', (tester) async {
    await _pump(
      tester,
      (c) => Background(context: c, url: 'https://example.test/bg.jpg'),
      size: const Size(1000, 700),
    );

    final image =
        tester.widget<CachedNetworkImage>(find.byType(CachedNetworkImage));
    expect(image.memCacheWidth, 1024);
  });
}
