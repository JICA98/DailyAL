import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/widgets/customfuture.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  setUp(() async {
    await S.load(const Locale('en'));
  });

  testWidgets('CFutureBuilder leaves the loader when the future fails',
      (tester) async {
    await tester.pumpWidget(_host(
      CFutureBuilder<int>(
        future: Future<int>.delayed(
          Duration.zero,
          () => throw Exception('boom'),
        ),
        done: (_) => const Text('done'),
        loadingChild: const Text('loading'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('loading'), findsNothing);
    expect(find.text('done'), findsNothing);
    expect(find.text(S.current.Error_Loading_Content), findsOneWidget);
    expect(find.text(S.current.refresh), findsNothing);
  });

  testWidgets('StateFullFutureWidget retries a failed future', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(
      StateFullFutureWidget<int>(
        future: () async {
          calls++;
          if (calls == 1) throw Exception('boom');
          return 42;
        },
        done: (snapshot) => Text('value ${snapshot.data}'),
        loadingChild: const Text('loading'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('loading'), findsNothing);
    await tester.tap(find.text(S.current.refresh));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('value 42'), findsOneWidget);
  });
}
