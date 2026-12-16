import 'package:dailyanimelist/util/app_scroll_behavior.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<double> _dragHorizontalList(
  WidgetTester tester,
  PointerDeviceKind kind, {
  ScrollBehavior? behavior,
}) async {
  final controller = ScrollController();
  addTearDown(controller.dispose);

  await tester.pumpWidget(MaterialApp(
    scrollBehavior: behavior,
    home: Scaffold(
      body: SizedBox(
        height: 120,
        child: ListView.builder(
          controller: controller,
          scrollDirection: Axis.horizontal,
          itemCount: 30,
          itemBuilder: (_, i) => SizedBox(width: 100, child: Text('item $i')),
        ),
      ),
    ),
  ));

  final gesture = await tester.startGesture(
    tester.getCenter(find.byType(ListView)),
    kind: kind,
  );
  await gesture.moveBy(const Offset(-300, 0));
  await gesture.up();
  await tester.pumpAndSettle();
  return controller.offset;
}

void main() {
  testWidgets('a mouse drag does not scroll with the default behavior',
      (tester) async {
    expect(await _dragHorizontalList(tester, PointerDeviceKind.mouse), 0);
  });

  testWidgets('a mouse drag scrolls with the app behavior', (tester) async {
    final offset = await _dragHorizontalList(
      tester,
      PointerDeviceKind.mouse,
      behavior: const AppScrollBehavior(),
    );
    expect(offset, 300);
  });

  testWidgets('a finger drag still scrolls with the app behavior',
      (tester) async {
    final offset = await _dragHorizontalList(
      tester,
      PointerDeviceKind.touch,
      behavior: const AppScrollBehavior(),
    );
    expect(offset, 300);
  });
}
