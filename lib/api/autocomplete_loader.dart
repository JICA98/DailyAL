import 'dart:convert';

import 'package:dailyanimelist/cache/cachemanager.dart';
import 'package:dal_commons/commons.dart';
import 'package:http/http.dart' as http;

class AutoCompleteLoader {
  static const _service = 'autocomplete';
  static const _key = 'anime';
  static const _cacheSeconds = 60 * 60 * 24 * 7;
  static const _requestTimeout = Duration(seconds: 10);

  static Future<List<AnimeAutoComplete>?> load({
    required Future<String> Function() baseUrl,
    required Map<String, String> Function() headers,
  }) async {
    final cached = await _fromCache();
    if (cached != null) {
      logDal('Using cached data for autocomplete');
      return cached;
    }
    try {
      final apiURL = await baseUrl();
      logDal('Sending request to $apiURL for autocomplete');
      final response = await http
          .get(Uri.parse('$apiURL/anime'), headers: {...headers()})
          .timeout(_requestTimeout);
      if (response.statusCode != 200) {
        logDal('autocomplete request failed: ${response.statusCode}');
        return null;
      }
      final decodedBody = utf8.decode(response.bodyBytes);
      final list = AnimeAutoComplete.fromList(jsonDecode(decodedBody));
      await CacheManager.instance
          .setValueForServiceAutoExpireIn(_service, _key, decodedBody);
      return list;
    } catch (e) {
      logDal(e);
      return null;
    }
  }

  static Future<List<AnimeAutoComplete>?> _fromCache() async {
    try {
      final cachedData = await CacheManager.instance
          .getValueForServiceAutoExpire(_service, _key, _cacheSeconds);
      if (cachedData != null) {
        return AnimeAutoComplete.fromList(jsonDecode(cachedData));
      }
    } catch (e) {
      logDal(e);
    }
    return null;
  }
}
