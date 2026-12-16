import 'package:dailyanimelist/api/anilist/anilist_service.dart';
import 'package:dailyanimelist/util/episode_alert_planner.dart';
import 'package:dal_commons/dal_commons.dart';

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
/// Needs no AniList login. A show AniList does not know, a failed request or
/// a response in an unexpected shape is simply absent; this never throws.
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
      final data = await _page(batch, page);
      if (data == null) break;
      try {
        result.addAll(parseAniListSchedule(data));
        hasNext = data['pageInfo']?['hasNextPage'] == true;
      } catch (e) {
        logDal('AniList schedule parse error: $e');
        break;
      }
      page++;
    }
  }
  return result;
}

Map<int, List<AiringEpisode>> parseAniListSchedule(Map<String, dynamic> page) {
  final result = <int, List<AiringEpisode>>{};
  final media = page['media'];
  if (media is! List) return result;
  for (final entry in media) {
    if (entry is! Map) continue;
    final malId = entry['idMal'];
    final schedule = entry['airingSchedule'];
    final nodes = schedule is Map ? schedule['nodes'] : null;
    if (malId is! int || nodes is! List) continue;
    final episodes = [
      for (final node in nodes)
        if (node is Map && node['episode'] is int && node['airingAt'] is int)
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

Future<Map<String, dynamic>?> _page(List<int> ids, int page) async {
  final body = await AniListService.request(
    _query,
    variables: {'ids': ids, 'page': page},
    timeout: _timeout,
  );
  final data = body?['data'];
  final result = data is Map ? data['Page'] : null;
  return result is Map<String, dynamic> ? result : null;
}
