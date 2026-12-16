import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/pages/animedetailed/videoswidget.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('video tiles decode near the size they are shown at',
      (tester) async {
    await S.load(const Locale('en'));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final videos = ExternalAnimeVideo.fromJson({
      'promo': [
        {
          'title': 'PV',
          'trailer': {
            'url': 'https://youtube.test/watch?v=1',
            'images': {'large_image_url': 'https://x.test/thumb.jpg'},
          },
        },
      ],
    });

    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(
        body: VideosWidget(horizPadding: 0, videos: videos),
      ),
    ));
    await tester.pump();

    final ink = tester.widgetList<Ink>(find.byType(Ink)).firstWhere(
          (i) => (i.decoration as BoxDecoration?)?.image != null,
        );
    final thumb = (ink.decoration as BoxDecoration).image!.image;
    expect(thumb, isA<ResizeImage>());
    expect((thumb as ResizeImage).width, lessThanOrEqualTo(256));

    final icon = tester.widget<Image>(find.byType(Image).first).image;
    expect(icon, isA<ResizeImage>());
    expect((icon as ResizeImage).width, lessThanOrEqualTo(64));
  });
}
