import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/pages/search/allrankingwidget.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/avatarwidget.dart';
import 'package:dailyanimelist/util/image_decode.dart';
import 'package:dailyanimelist/widgets/home/animecard.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';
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
  final finder = find.byType(CachedNetworkImage).first;
  final image = tester.widget<CachedNetworkImage>(finder);
  // The library gives a custom imageBuilder the unresized provider, so the
  // card has to resize it itself; check what the builder actually draws.
  final built = image.imageBuilder!(
    tester.element(finder),
    NetworkImage('https://x.test/large.jpg'),
  ) as Stack;
  final drawn = ((built.children.first as Ink).decoration as BoxDecoration)
      .image!
      .image;
  FlutterError.onError = previous;
  tester.takeException();
  return drawn is ResizeImage ? drawn.width : null;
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

  group('fallback pictures', () {
    ImageProvider fallbackOf(WidgetTester tester, Widget image) {
      final finder = find.byType(CachedNetworkImage);
      final cached = tester.widget<CachedNetworkImage>(finder);
      final built = cached.errorWidget!(
        tester.element(finder),
        'https://x.test/missing.png',
        Exception('404'),
      ) as Container;
      return (((built.child as Ink).decoration as BoxDecoration)
              .image!
              .image);
    }

    Future<void> pump(WidgetTester tester, Widget child) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final previous = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exception is NetworkImageLoadException) return;
        previous?.call(details);
      };
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
      FlutterError.onError = previous;
      tester.takeException();
    }

    testWidgets('are decoded at the size the avatar is shown at',
        (tester) async {
      await pump(
        tester,
        const SizedBox(
          width: 31,
          height: 31,
          child: AvatarWidget(
            width: 31,
            height: 31,
            url: 'https://x.test/missing.png',
            useUserImageOnError: false,
          ),
        ),
      );

      final fallback = fallbackOf(tester, const SizedBox());
      expect(fallback, isA<ResizeImage>());
      expect((fallback as ResizeImage).width, 64);
    });

    testWidgets('are decoded at the size an aspect avatar is shown at',
        (tester) async {
      await pump(
        tester,
        SizedBox(
          width: 31,
          height: 31,
          child: AvatarAspect(
            url: 'https://x.test/missing.png',
            useUserImageOnError: false,
          ),
        ),
      );

      final fallback = fallbackOf(tester, const SizedBox());
      expect(fallback, isA<ResizeImage>());
      expect((fallback as ResizeImage).width, 64);
    });

    testWidgets('are capped when the shown size is unknown', (tester) async {
      await pump(
        tester,
        Builder(
          builder: (context) => cachedImage(
            null,
            'https://x.test/missing.png',
            useUserImageOnError: false,
          ),
        ),
      );

      final fallback = fallbackOf(tester, const SizedBox());
      expect(fallback, isA<ResizeImage>());
      expect((fallback as ResizeImage).width, lessThanOrEqualTo(384));
    });
  });

  group('avatar widget', () {
    testWidgets('decodes a tall news thumbnail near its shown size',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final previous = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exception is NetworkImageLoadException) return;
        previous?.call(details);
      };

      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: AvatarWidget(
            height: 220,
            width: 120,
            url: 'https://x.test/news.jpg',
          ),
        ),
      ));
      final finder = find.byType(CachedNetworkImage);
      final image = tester.widget<CachedNetworkImage>(finder);
      final built = image.imageBuilder!(
        tester.element(finder),
        NetworkImage('https://x.test/news.jpg'),
      ) as Ink;
      final drawn = ((built.decoration) as BoxDecoration).image!.image;
      FlutterError.onError = previous;
      tester.takeException();

      expect(drawn, isA<ResizeImage>());
      expect((drawn as ResizeImage).width, 192);
    });
  });

  group('category tile', () {
    testWidgets('decodes its picture near the tile width', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final previous = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exception is NetworkImageLoadException) return;
        previous?.call(details);
      };

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => imageTextCard(
              context: context,
              borderRadius: BorderRadius.circular(8),
              onTap: () {},
              imageUrl: 'https://x.test/upcoming_anime.jpg',
              text: 'Upcoming',
            ),
          ),
        ),
      ));
      final provider = tester.widget<Image>(find.byType(Image)).image;
      FlutterError.onError = previous;
      tester.takeException();

      expect(provider, isA<ResizeImage>());
      expect((provider as ResizeImage).width, 192);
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
