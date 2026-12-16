import 'dart:convert';
import 'dart:io';

import 'package:dailyanimelist/cache/cachemanager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _bigUrl = 'https://api.myanimelist.net/v2/users/@me/animelist?limit=1000';
const _smallUrl = 'https://api.myanimelist.net/v2/anime/1';
const _bookmarks = 'stream-utils-book_marks-init-data';

Map<String, dynamic> _payload(int items) => {
      'data': List.generate(items, (i) => {'id': i, 'title': 'Title number $i'}),
      'lastUpdated': DateTime.now().toString(),
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  late Directory dir;
  late CacheManager cache;

  Future<void> start(Map<String, Object> initial) async {
    SharedPreferences.setMockInitialValues(initial);
    CacheManager.pref = null;
    prefs = await SharedPreferences.getInstance();
    CacheManager.pref = prefs;
  }

  List<File> contentFiles() {
    final folder = Directory('${dir.path}/content_cache');
    return folder.existsSync()
        ? folder.listSync().whereType<File>().toList()
        : [];
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('content_cache_test');
    CacheManager.cacheDirectoryProvider = () async => dir;
    cache = CacheManager.instance;
    addTearDown(() => dir.deleteSync(recursive: true));
    await start({});
  });

  test('a large response goes to a file and is read back', () async {
    final big = _payload(5000);

    await cache.setCachedJson(_bigUrl, big, allowFile: true);

    expect(prefs.getString(_bigUrl), isNull);
    expect(contentFiles(), hasLength(1));
    expect(await cache.getCachedContent(_bigUrl), jsonDecode(jsonEncode(big)));
  });

  test('a small response stays in preferences', () async {
    await cache.setCachedJson(_smallUrl, _payload(3), allowFile: true);

    expect(prefs.getString(_smallUrl), isNotNull);
    expect(contentFiles(), isEmpty);
  });

  test('without the opt-in a large value stays in preferences', () async {
    await cache.setCachedJson(_bookmarks, _payload(5000));

    expect(prefs.getString(_bookmarks), isNotNull);
    expect(contentFiles(), isEmpty);
  });

  test('refreshing a large entry removes its old copy from preferences',
      () async {
    await start({_bigUrl: jsonEncode(_payload(5000))});

    await cache.setCachedJson(_bigUrl, _payload(5000), allowFile: true);

    expect(prefs.getString(_bigUrl), isNull);
    expect(contentFiles(), hasLength(1));
  });

  test('an entry that becomes small no longer reads a stale file', () async {
    await cache.setCachedJson(_bigUrl, _payload(5000), allowFile: true);

    await cache.setCachedJson(_bigUrl, _payload(2), allowFile: true);

    expect(contentFiles(), isEmpty);
    final read = await cache.getCachedContent(_bigUrl);
    expect((read['data'] as List), hasLength(2));
  });

  test('signing out deletes cached files and keeps device data', () async {
    await start({'user': '{}', _bookmarks: '{}'});
    await cache.setCachedJson(_bigUrl, _payload(5000), allowFile: true);

    await cache.resetAccountData();

    expect(contentFiles(), isEmpty);
    expect(prefs.getString('user'), isNotNull);
    expect(prefs.getString(_bookmarks), isNotNull);
  });

  group('tidyContentCache', () {
    test('deletes files older than 14 days and keeps newer ones', () async {
      await cache.setCachedJson(_bigUrl, _payload(5000), allowFile: true);
      await cache.setCachedJson('$_bigUrl&b', _payload(5000), allowFile: true);
      contentFiles()
          .first
          .setLastModifiedSync(DateTime.now().subtract(const Duration(days: 15)));

      await cache.tidyContentCache();

      expect(contentFiles(), hasLength(1));
    });

    test('moves old large URL entries out of preferences once', () async {
      await start({
        _bigUrl: jsonEncode(_payload(5000)),
        _smallUrl: jsonEncode(_payload(3)),
        _bookmarks: jsonEncode(_payload(5000)),
        'user': '{}',
      });

      await cache.tidyContentCache();

      expect(prefs.getString(_bigUrl), isNull);
      expect(prefs.getString(_smallUrl), isNotNull);
      expect(prefs.getString(_bookmarks), isNotNull);
      expect(prefs.getString('user'), isNotNull);

      await prefs.setString(_bigUrl, jsonEncode(_payload(5000)));
      await cache.tidyContentCache();
      expect(prefs.getString(_bigUrl), isNotNull,
          reason: 'the sweep should only run once');
    });
  });
}
