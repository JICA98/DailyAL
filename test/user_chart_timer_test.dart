import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/user/userchart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  setUp(() async {
    await S.load(const Locale('en'));
    user = User.fromJson({});
  });

  testWidgets('does not throw while the chart data is still loading',
      (tester) async {
    await tester.pumpWidget(_host(UserChart(data: null)));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 2));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not throw for an empty data list', (tester) async {
    await tester.pumpWidget(_host(UserChart(data: const [])));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 2));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('stops its timer when removed from the tree', (tester) async {
    await tester.pumpWidget(_host(UserChart(data: null)));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(_host(const SizedBox()));
  });
}
