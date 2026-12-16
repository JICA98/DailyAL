import 'package:dailyanimelist/widgets/common/max_content_width.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Rect> _contentRect(WidgetTester tester, double windowWidth) async {
  tester.view.physicalSize = Size(windowWidth, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const MaterialApp(
    home: MaxContentWidth(child: SizedBox.expand(key: ValueKey('content'))),
  ));
  return tester.getRect(find.byKey(const ValueKey('content')));
}

void main() {
  testWidgets('caps and centers content on a very wide window', (tester) async {
    final rect = await _contentRect(tester, 2400);

    expect(rect.width, MaxContentWidth.maxWidth);
    expect(rect.left, (2400 - MaxContentWidth.maxWidth) / 2);
    expect(rect.height, 900);
  });

  testWidgets('leaves a 1920 window with equal side margins', (tester) async {
    final rect = await _contentRect(tester, 1920);

    expect(rect.width, 1600);
    expect(rect.left, 160);
  });

  testWidgets('does not change windows at or below the cap', (tester) async {
    expect((await _contentRect(tester, 1300)).width, 1300);
    expect((await _contentRect(tester, 1600)).width, 1600);
  });
}
