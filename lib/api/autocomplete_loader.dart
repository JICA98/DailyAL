import 'dart:convert';
import 'dart:io';

import 'package:dailyanimelist/cache/cachemanager.dart';
import 'package:dal_commons/commons.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class AutoCompleteLoader {
  static const _service = 'autocomplete';
  static const _key = 'anime';
  static const _fileName = 'autocomplete_anime.json';
  static const _cacheSeconds = 60 * 60 * 24 * 7;
  static const _requestTimeout = Duration(seconds: 10);

  static Future<Directory> Function() directoryProvider =
      getApplicationSupportDirectory;

  static Future<List<AnimeAutoComplete>?> load({
    required Future<String> Function() baseUrl,
    required Map<String, String> Function() headers,
  }) async {
    final cached = await _fromFile() ?? await _migrateFromPreferences();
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
      await _writeFile(decodedBody);
      return list;
    } catch (e) {
      logDal(e);
      return null;
    }
  }

  static Future<File> _file() async =>
      File('${(await directoryProvider()).path}/$_fileName');

  static Future<List<AnimeAutoComplete>?> _fromFile() async {
    try {
      final file = await _file();
      if (!file.existsSync()) return null;
      final age = DateTime.now().difference(file.lastModifiedSync());
      if (age.inSeconds > _cacheSeconds) return null;
      return AnimeAutoComplete.fromList(jsonDecode(await file.readAsString()));
    } catch (e) {
      logDal(e);
      return null;
    }
  }

  static Future<void> _writeFile(String body) async {
    try {
      final file = await _file();
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(body);
      await temp.rename(file.path);
    } catch (e) {
      logDal(e);
    }
  }

  /// The list used to live in SharedPreferences, where every write of any
  /// key re-encodes the whole store. Move it out once and drop the old value.
  static Future<List<AnimeAutoComplete>?> _migrateFromPreferences() async {
    final manager = CacheManager.instance;
    if (await manager.getValueForService(_service, _key) == null) return null;
    List<AnimeAutoComplete>? list;
    try {
      final body = await manager.getValueForServiceAutoExpire(
          _service, _key, _cacheSeconds);
      if (body != null) {
        list = AnimeAutoComplete.fromList(jsonDecode(body));
        await _writeFile(body);
      }
    } catch (e) {
      logDal(e);
    }
    await manager.removeValueForService(_service, _key);
    return list;
  }
}
