import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/user/userchart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() async {
    await S.load(const Locale('en'));
    user = User.fromJson({});
  });

  testWidgets('builds on the first frame when data is already available',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: UserChart(data: const [1, 2, 3, 4, 5])),
    ));

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });
}
