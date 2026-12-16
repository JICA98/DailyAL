import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:dailyanimelist/util/episode_alert_planner.dart';

const aniListUrl = 'https://graphql.anilist.co';

const _batchSize = 50;
const _timeout = Duration(seconds: 10);

const _query = r'''
query ($ids: [Int], $page: Int) {
  Page(page: $page, perPage: 50) {
    pageInfo { hasNextPage }
    media(idMal_in: $ids, type: ANIME) {
      idMal
      airingSchedule(notYetAired: true, perPage: 6) {
        nodes { episode airingAt }
      }
    }
  }
}
''';

/// Upcoming episodes with real air times from AniList, keyed by MAL id.
/// A show AniList does not know, or a failed request, is simply absent.
Future<Map<int, List<AiringEpisode>>> fetchAniListSchedule(
  Iterable<int> malIds,
) async {
  final ids = malIds.toSet().toList();
  final result = <int, List<AiringEpisode>>{};
  for (var start = 0; start < ids.length; start += _batchSize) {
    final batch = ids.skip(start).take(_batchSize).toList();
    var page = 1;
    var hasNext = true;
    while (hasNext) {
      final data = await _post(batch, page);
      if (data == null) break;
      result.addAll(parseAniListSchedule(data));
      hasNext = data['pageInfo']?['hasNextPage'] == true;
      page++;
    }
  }
  return result;
}

Map<int, List<AiringEpisode>> parseAniListSchedule(Map<String, dynamic> page) {
  final result = <int, List<AiringEpisode>>{};
  for (final media in (page['media'] as List? ?? const [])) {
    final malId = media['idMal'];
    final nodes = media['airingSchedule']?['nodes'] as List?;
    if (malId is! int || nodes == null) continue;
    final episodes = [
      for (final node in nodes)
        if (node['episode'] is int && node['airingAt'] is int)
          AiringEpisode(
            node['episode'] as int,
            DateTime.fromMillisecondsSinceEpoch(
              (node['airingAt'] as int) * 1000,
            ),
          ),
    ]..sort((a, b) => a.episode.compareTo(b.episode));
    if (episodes.isNotEmpty) result[malId] = episodes;
  }
  return result;
}

Future<Map<String, dynamic>?> _post(List<int> ids, int page) async {
  try {
    final response = await http
        .post(
          Uri.parse(aniListUrl),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'query': _query,
            'variables': {'ids': ids, 'page': page},
          }),
        )
        .timeout(_timeout);
    if (response.statusCode != 200) return null;
    final body = jsonDecode(response.body);
    if (body is! Map) return null;
    final data = body['data'];
    final result = data is Map ? data['Page'] : null;
    return result is Map<String, dynamic> ? result : null;
  } catch (_) {
    return null;
  }
}
