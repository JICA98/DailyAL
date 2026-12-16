import 'package:cached_network_image/cached_network_image.dart';
import 'package:dailyanimelist/pages/animedetailed/adaptations.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('adaptation cards decode their faint cover near the card size',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception is NetworkImageLoadException) return;
      previous?.call(details);
    };

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AdaptationsWidget(
          imageUrl: 'https://x.test/cover.jpg',
          nodes: [Node(id: 1, title: 'Movie')],
        ),
      ),
    ));
    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    FlutterError.onError = previous;
    tester.takeException();

    expect(image.memCacheWidth, isNotNull);
    expect(image.memCacheWidth, lessThanOrEqualTo(256));
  });
}
