import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/selectbottom.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<List<String>> _open(WidgetTester tester, double windowWidth) async {
  SharedPreferences.setMockInitialValues({});
  await S.load(const Locale('en'));
  user = User.fromJson({});
  tester.view.physicalSize = Size(windowWidth, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final picked = <String>[];
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: const [S.delegate],
    supportedLocales: S.delegate.supportedLocales,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 100),
          child: SelectButton(
            key: const Key('select'),
            options: const ['watching', 'completed', 'dropped'],
            displayValues: const ['Watching', 'Completed', 'Dropped'],
            selectedOption: 'watching',
            onChanged: picked.add,
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.byKey(const Key('select')));
  await tester.pumpAndSettle();
  return picked;
}

void main() {
  testWidgets('a wide window opens a menu under the button', (tester) async {
    final picked = await _open(tester, 1400);

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(PopupMenuItem<String>), findsNWidgets(3));
    final button = tester.getRect(find.byKey(const Key('select')));
    final firstItem = tester.getRect(find.byType(PopupMenuItem<String>).first);
    expect(firstItem.top, greaterThanOrEqualTo(button.top));
    expect(firstItem.top, lessThan(button.bottom + 80));
    expect(firstItem.left, closeTo(button.left, 40));

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();

    expect(picked, ['completed']);
    expect(find.byType(PopupMenuItem<String>), findsNothing);
  });

  testWidgets('a phone-sized window still opens a bottom sheet',
      (tester) async {
    await _open(tester, 400);

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(PopupMenuItem<String>), findsNothing);
  });
}
