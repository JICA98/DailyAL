import 'package:dailyanimelist/widgets/common/desktop_shortcuts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Calls {
  int refresh = 0;
  int search = 0;
  int back = 0;
}

Future<_Calls> _pump(WidgetTester tester, {Widget? body}) async {
  final calls = _Calls();
  await tester.pumpWidget(MaterialApp(
    home: DesktopShortcuts(
      onRefresh: () => calls.refresh++,
      onSearch: () => calls.search++,
      onBack: () => calls.back++,
      child: Scaffold(body: body ?? const SizedBox()),
    ),
  ));
  await tester.pump();
  return calls;
}

Future<void> _chord(
  WidgetTester tester,
  LogicalKeyboardKey modifier,
  LogicalKeyboardKey key,
) async {
  await tester.sendKeyDownEvent(modifier);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(modifier);
}

void main() {
  testWidgets('F5 and Ctrl+R refresh', (tester) async {
    final calls = await _pump(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.f5);
    await _chord(tester, LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyR);

    expect(calls.refresh, 2);
  });

  testWidgets('Ctrl+K opens search', (tester) async {
    final calls = await _pump(tester);

    await _chord(tester, LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyK);

    expect(calls.search, 1);
  });

  testWidgets('Alt+Left and Esc go back', (tester) async {
    final calls = await _pump(tester);

    await _chord(
        tester, LogicalKeyboardKey.altLeft, LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);

    expect(calls.back, 2);
  });

  testWidgets('Esc is ignored while typing in a text field', (tester) async {
    final calls = await _pump(tester, body: const TextField());
    await tester.tap(find.byType(TextField));
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);

    expect(calls.back, 0);
  });
}
