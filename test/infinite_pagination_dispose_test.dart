import 'dart:async';

import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/widgets/customfuture.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Completer<List<int>> completer) => MaterialApp(
      home: Scaffold(
        body: InfinitePagination<int>(
          future: (_) => completer.future,
          pageSize: 10,
          itemBuilder: (_, item, __) => Text('item $item'),
        ),
      ),
    );

void main() {
  setUp(() async {
    await S.load(const Locale('en'));
  });

  for (final fails in [true, false]) {
    testWidgets(
        'a page that ${fails ? 'fails' : 'loads'} after the list is gone '
        'does not touch the disposed controller', (tester) async {
      final completer = Completer<List<int>>();
      await tester.pumpWidget(_host(completer));
      await tester.pump();

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      if (fails) {
        completer.completeError(Exception('late failure'));
      } else {
        completer.complete([1, 2, 3]);
      }
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  }
}
