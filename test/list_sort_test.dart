import 'package:dailyanimelist/enums.dart';
import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/screens/generalsearchscreen.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/widgets/listsortfilter.dart';
import 'package:dal_commons/commons.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

int _toJsonCalls = 0;

class _CountingAnime extends AnimeDetailed {
  _CountingAnime(int id)
      : super(
          id: id,
          title: 'Anime ${(id * 7919 % 100003).toString().padLeft(6, '0')}',
          mean: ((id * 7919) % 100003) / 1000,
          numEpisodes: 1 + (id * 31) % 5000,
        );

  @override
  Map<String, dynamic> toJson() {
    _toJsonCalls++;
    return super.toJson();
  }
}

SortFilterDisplay _sortBy(String value, SortOrder order) => SortFilterDisplay(
      sort: SortOption(name: value, value: value, order: order),
      displayOption: const DisplayOption(
        displayType: DisplayType.list_vert,
        displaySubType: DisplaySubType.comfortable,
      ),
      filterOutputs: const {},
    );

Future<List<BaseNode>> _sort(
  List<BaseNode> nodes,
  String value,
  SortOrder order,
) {
  return http.runWithClient(
    () => getSortedFilteredData(nodes, false, _sortBy(value, order), 'anime'),
    () => MockClient((_) async => http.Response('{}', 404)),
  );
}

List<BaseNode> _nodes(int count) => List.generate(
      count,
      (i) => BaseNode(content: _CountingAnime(i + 1)),
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'MAL_CLIENT_ID=test\nAPP_CONFIG_URL=https://config.test',
    );
    user = User.fromJson({});
  });

  test('serializes each item once instead of once per comparison', () async {
    final nodes = _nodes(2000);
    _toJsonCalls = 0;

    await _sort(nodes, 'mean', SortOrder.Descending);

    expect(_toJsonCalls, lessThanOrEqualTo(nodes.length));
  });

  test('sorts by score in both directions', () async {
    final nodes = _nodes(300);

    final descending = await _sort(nodes, 'mean', SortOrder.Descending);
    final ascending = await _sort(nodes, 'mean', SortOrder.Ascending);

    final desc = descending.map((e) => (e.content as AnimeDetailed).mean!);
    final asc = ascending.map((e) => (e.content as AnimeDetailed).mean!);
    expect(desc.toList(), [...desc]..sort((a, b) => b.compareTo(a)));
    expect(asc.toList(), [...asc]..sort());
  });

  test('sorts by title and by episode count', () async {
    final nodes = _nodes(300);

    final byTitle = await _sort(nodes, 'anime_title', SortOrder.Ascending);
    final titles = byTitle.map((e) => (e.content as AnimeDetailed).title!);
    expect(titles.toList(), [...titles]..sort());

    final byEpisodes = await _sort(nodes, 'num_episodes', SortOrder.Descending);
    final episodes =
        byEpisodes.map((e) => (e.content as AnimeDetailed).numEpisodes!);
    expect(episodes.toList(), [...episodes]..sort((a, b) => b.compareTo(a)));
  });
}
