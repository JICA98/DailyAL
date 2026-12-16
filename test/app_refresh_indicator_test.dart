import 'package:dailyanimelist/widgets/common/app_refresh_indicator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visibility_detector/visibility_detector.dart';

Widget _list(Future<void> Function() onRefresh, {Key? key}) {
  return AppRefreshIndicator(
    key: key,
    onRefresh: onRefresh,
    child: ListView(children: const [SizedBox(height: 50, child: Text('row'))]),
  );
}

void main() {
  setUp(() {
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  testWidgets(
    'keeps the pull gesture on touch platforms',
    (tester) async {
      await tester.pumpWidget(MaterialApp(home: _list(() async {})));
      expect(find.byType(RefreshIndicator), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'has no pull gesture on desktop',
    (tester) async {
      await tester.pumpWidget(MaterialApp(home: _list(() async {})));
      expect(find.byType(RefreshIndicator), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'F5 refresh reaches only the area that is on screen',
    (tester) async {
      var shown = 0;
      var hidden = 0;
      await tester.pumpWidget(MaterialApp(
        home: Column(children: [
          Offstage(child: SizedBox(height: 100, child: _list(() async => hidden++))),
          SizedBox(height: 100, child: _list(() async => shown++)),
        ]),
      ));
      await tester.pump(const Duration(milliseconds: 10));

      expect(DesktopRefresh.refresh(), isTrue);

      expect(shown, 1);
      expect(hidden, 0);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'F5 refresh does nothing once the area is gone',
    (tester) async {
      var refreshes = 0;
      await tester.pumpWidget(MaterialApp(
        home: SizedBox(height: 100, child: _list(() async => refreshes++)),
      ));
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pump(const Duration(milliseconds: 10));

      expect(DesktopRefresh.refresh(), isFalse);
      expect(refreshes, 0);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
}
