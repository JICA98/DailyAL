import 'dart:convert';

import 'package:dailyanimelist/api/anilist/anilist_schedule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _media(int malId, List<List<int>> episodes) => {
      'idMal': malId,
      'airingSchedule': {
        'nodes': [
          for (final e in episodes) {'episode': e[0], 'airingAt': e[1]},
        ],
      },
    };

http.Response _page(List<Map<String, dynamic>> media, {bool next = false}) =>
    http.Response(
      jsonEncode({
        'data': {
          'Page': {
            'pageInfo': {'hasNextPage': next},
            'media': media,
          },
        },
      }),
      200,
    );

void main() {
  test('parses upcoming episodes in order with their real air times', () async {
    final result = await http.runWithClient(
      () => fetchAniListSchedule([59088]),
      () => MockClient((_) async => _page([
            _media(59088, [
              [13, 1798215780],
              [12, 1797610980],
            ]),
          ])),
    );

    expect(result.keys, [59088]);
    expect(result[59088]!.map((e) => e.episode), [12, 13]);
    expect(result[59088]!.first.date.millisecondsSinceEpoch, 1797610980000);
  });

  test('a show without upcoming episodes is left out', () async {
    final result = await http.runWithClient(
      () => fetchAniListSchedule([1, 2]),
      () => MockClient((_) async => _page([
            _media(1, []),
            _media(2, [
              [3, 1797610980],
            ]),
          ])),
    );

    expect(result.keys, [2]);
  });

  test('requests ids in batches of 50 and follows further pages', () async {
    final bodies = <Map<String, dynamic>>[];
    await http.runWithClient(
      () => fetchAniListSchedule(List.generate(120, (i) => i + 1)),
      () => MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        bodies.add(body['variables']);
        return _page([], next: body['variables']['page'] == 1 && bodies.length == 1);
      }),
    );

    expect(bodies.map((b) => (b['ids'] as List).length), [50, 50, 50, 20]);
    expect(bodies.map((b) => b['page']), [1, 2, 1, 1]);
  });

  test('a failed request gives no data instead of throwing', () async {
    final result = await http.runWithClient(
      () => fetchAniListSchedule([59088]),
      () => MockClient((_) async => http.Response('rate limited', 429)),
    );

    expect(result, isEmpty);
  });

  test('an invalid body gives no data instead of throwing', () async {
    final result = await http.runWithClient(
      () => fetchAniListSchedule([59088]),
      () => MockClient((_) async => http.Response('<html>', 200)),
    );

    expect(result, isEmpty);
  });

  test('a response in an unexpected shape gives no data instead of throwing',
      () async {
    final result = await http.runWithClient(
      () => fetchAniListSchedule([59088]),
      () => MockClient((_) async => http.Response(
            jsonEncode({
              'data': {
                'Page': {
                  'pageInfo': {'hasNextPage': false},
                  'media': [
                    null,
                    'x',
                    {'idMal': 1, 'airingSchedule': 'none'},
                    {
                      'idMal': 2,
                      'airingSchedule': {
                        'nodes': [null, {'episode': 3, 'airingAt': 1798215780}],
                      },
                    },
                  ],
                },
              },
            }),
            200,
          )),
    );

    expect(result.keys, [2]);
    expect(result[2]!.single.episode, 3);
  });

  test('requests are anonymous', () async {
    String? authorization = 'unset';
    await http.runWithClient(
      () => fetchAniListSchedule([59088]),
      () => MockClient((request) async {
        authorization = request.headers['Authorization'];
        return _page([]);
      }),
    );

    expect(authorization, isNull);
  });
}
