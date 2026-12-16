import 'package:dailyanimelist/widgets/loading/loadingcard.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a card as tall as its row does not overflow', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          height: 280,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: const [LoadingCard(height: 280, width: 180)],
          ),
        ),
      ),
    ));

    expect(tester.takeException(), isNull);
  });

  testWidgets('a card in a row with no height limit keeps its own height',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: const [LoadingCard(height: 150, width: 140)],
          ),
        ),
      ),
    ));

    expect(tester.takeException(), isNull);
    final placeholder = tester.getSize(find
        .descendant(
          of: find.byType(LoadingCard),
          matching: find.byType(Material),
        )
        .first);
    expect(placeholder.height, 150);
  });

  testWidgets('a card in a taller row keeps its own height', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          height: 400,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: const [LoadingCard(height: 150, width: 100)],
          ),
        ),
      ),
    ));

    expect(tester.takeException(), isNull);
    final placeholder = find.byType(Material).evaluate().isNotEmpty
        ? tester.getSize(find
            .descendant(
              of: find.byType(LoadingCard),
              matching: find.byType(Material),
            )
            .first)
        : Size.zero;
    expect(placeholder.height, 150);
  });
}
