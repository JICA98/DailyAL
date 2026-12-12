import 'package:dailyanimelist/screens/contentdetailedscreen.dart';
import 'package:dailyanimelist/screens/openscreen.dart';
import 'package:dailyanimelist/screens/unhandled_link_screen.dart';
import 'package:dailyanimelist/util/pathutils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const unresolvable = ['anime/1', 'character/abc', 'profile/someone'];

  group('opened from inside the app', () {
    for (final route in unresolvable) {
      test('"$route" shows the unhandled link page', () async {
        final widget = await DalPathUtils.resolveRoute(
          route,
          fromExistingScreen: true,
        );
        expect(widget, isA<UnhandledLinkScreen>());
      });
    }

    test('a valid route resolves to its page', () async {
      final widget = await DalPathUtils.resolveRoute(
        'anime/1/Naruto',
        fromExistingScreen: true,
      );
      expect(widget, isA<ContentDetailedScreen>());
    });
  });

  group('opened at app start', () {
    for (final route in unresolvable) {
      test('"$route" falls back to the normal start screen', () async {
        final widget = await DalPathUtils.resolveRoute(
          route,
          fromExistingScreen: false,
        );
        expect(widget, isA<OpenScreen>());
        expect((widget as OpenScreen).loadWidget, isNull);
      });
    }

    test('a valid route is passed to the start screen', () async {
      final widget = await DalPathUtils.resolveRoute(
        'anime/1/Naruto',
        fromExistingScreen: false,
      );
      expect(widget, isA<OpenScreen>());
      expect((widget as OpenScreen).loadWidget, isA<ContentDetailedScreen>());
    });
  });
}
