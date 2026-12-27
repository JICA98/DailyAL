import 'dart:async';

import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/screens/generalsearchscreen.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/user/contentbuilder.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

BaseNode _node(int id, String title, {String? en, String? ja}) => BaseNode(
      content: AnimeDetailed(
        id: id,
        title: title,
        alternateTitles: en == null && ja == null
            ? null
            : AlternateTitles(synonyms: const [], en: en, ja: ja),
      ),
      myListStatus: MyAnimeListStatus(status: 'watching'),
    );

const _pageSize = 50;

final _titles = [
  for (var i = 0; i < 124; i++) 'Filler $i',
  'Ranma ½',
];

List<BaseNode> _page(int offset) => [
      for (var i = offset; i < offset + _pageSize && i < _titles.length; i++)
        _node(i + 1, _titles[i]),
    ];

void main() {
  group('searchBaseNodes', () {
    List<String?> search(List<BaseNode> nodes, String text) =>
        searchBaseNodes(nodes, text)
            .map((e) => (e.content as AnimeDetailed).title)
            .toList();

    test('ignores the case of the typed text', () {
      expect(search([_node(1, 'Ranma ½')], 'Ranma'), ['Ranma ½']);
      expect(search([_node(1, 'Ranma ½')], 'RANMA'), ['Ranma ½']);
    });

    test('ignores spaces around the typed text', () {
      expect(search([_node(1, 'Ranma ½')], ' ranma '), ['Ranma ½']);
    });

    test('finds an alternative title when the other one is missing', () {
      final node = _node(1, 'Shingeki no Kyojin', en: 'Attack on Titan');
      expect(search([node], 'attack'), ['Shingeki no Kyojin']);
    });

    test('does not return titles without a match', () {
      expect(search([_node(1, 'Naruto')], 'ranma'), isEmpty);
    });
  });

  group('search in a list', () {
    late List<int> offsets;
    late List<int> counts;

    Future<void> run(
      WidgetTester tester,
      Future<List<BaseNode>> Function(int offset) source,
      Future<void> Function() body,
    ) async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      dotenv.loadFromString(
        envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
      );
      await S.load(const Locale('en'));
      user = User.fromJson({});
      offsets = [];
      counts = [];
      // Too short to show a whole page, so only the first one loads by itself.
      tester.view.physicalSize = const Size(1200, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final previous = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exception is NetworkImageLoadException) return;
        if (details.exceptionAsString().contains('overflowed')) return;
        previous?.call(details);
      };
      await http.runWithClient(() async {
        await tester.pumpWidget(MaterialApp(
          localizationsDelegates: const [S.delegate],
          supportedLocales: S.delegate.supportedLocales,
          home: Scaffold(
            body: UserContentBuilder(
              username: '@me',
              pageSize: _pageSize,
              countChange: counts.add,
              customFuture: (input) {
                offsets.add(input.offset);
                return source(input.offset);
              },
            ),
          ),
        ));
        await _settle(tester);
        await body();
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      }, () => MockClient((_) async => http.Response('{}', 404)));
      FlutterError.onError = previous;
      tester.takeException();
    }

    testWidgets('finds an entry on a page that was not loaded yet',
        (tester) async {
      await run(tester, (offset) async => _page(offset), () async {
        expect(offsets, [0], reason: 'the rest is not needed without a search');

        await _search(tester, 'ranma');
        await _settle(tester);
        expect(find.text('Ranma ½'), findsOneWidget);
        expect(offsets, [0, 50, 100]);
        expect(counts.last, _titles.length,
            reason: 'the tab shows all loaded entries, not only the matches');
      });
    });

    testWidgets('does not report "no content" while pages are loading',
        (tester) async {
      final second = Completer<List<BaseNode>>();
      await run(
          tester,
          (offset) =>
              offset == 50 ? second.future : Future.value(_page(offset)),
          () async {
        await _search(tester, 'ranma');
        await _settle(tester);
        expect(find.text(S.current.No_Content), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        second.complete(_page(50));
        await _settle(tester);
        expect(find.text('Ranma ½'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      });
    });

    testWidgets('reports "no content" once everything is loaded',
        (tester) async {
      await run(tester, (offset) async => _page(offset), () async {
        await _search(tester, 'one piece');
        await _settle(tester);
        expect(find.text(S.current.No_Content), findsOneWidget);
        expect(offsets, [0, 50, 100]);
      });
    });

    testWidgets('stops at a failed page and goes on after a retry',
        (tester) async {
      final retried = Completer<List<BaseNode>>();
      var fails = true;
      await run(tester, (offset) async {
        if (offset != 50) return _page(offset);
        if (fails) throw Exception('offline');
        return retried.future;
      }, () async {
        await _search(tester, 'ranma');
        await _settle(tester);
        expect(offsets, [0, 50], reason: 'a failed page is not hammered');
        expect(find.text(S.current.No_Content), findsNothing);

        fails = false;
        await tester.tap(find.byKey(const ValueKey('retry_remaining_pages')));
        await _settle(tester);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        retried.complete(_page(50));
        await _settle(tester);
        expect(find.text('Ranma ½'), findsOneWidget);
      });
    });

    testWidgets('a refresh during a search loads the list again',
        (tester) async {
      await run(tester, (offset) async => _page(offset), () async {
        await _search(tester, 'ranma');
        await _settle(tester);
        offsets.clear();
        await tester.tap(find.byIcon(Icons.refresh));
        await tester.pump(const Duration(seconds: 1));
        await _settle(tester);
        expect(offsets, [0, 50, 100]);
        expect(find.text('Ranma ½'), findsOneWidget);
      });
    });

    testWidgets('ignores a page that arrives after a refresh', (tester) async {
      final stale = Completer<List<BaseNode>>();
      var refreshed = false;
      await run(
          tester,
          (offset) => offset == 50 && !refreshed
              ? stale.future
              : Future.value(_page(offset)), () async {
        await _search(tester, 'ranma');
        await _settle(tester);
        refreshed = true;
        await tester.tap(find.byIcon(Icons.refresh));
        await _settle(tester);
        expect(find.text('Ranma ½'), findsOneWidget);

        stale.complete(_page(50));
        await _settle(tester);
        await tester.enterText(find.byType(TextFormField), 'ranma ½');
        await _settle(tester);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      });
    });
  });
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.tap(find.byIcon(Icons.search));
  await _settle(tester);
  await tester.enterText(find.byType(TextFormField), text);
}

/// pumpAndSettle would never return while a progress indicator spins.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
