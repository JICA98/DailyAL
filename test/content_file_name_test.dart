import 'package:dailyanimelist/cache/cachemanager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cache file names stay the same 64-bit FNV-1a values', () {
    expect(CacheManager.contentFileNameFor(''), 'cbf29ce484222325.json');
    expect(CacheManager.contentFileNameFor('a'), 'af63dc4c8601ec8c.json');
    expect(
      CacheManager.contentFileNameFor(
        'https://api.myanimelist.net/v2/anime/21?fields=id,title&nsfw=0',
      ),
      'b8dd7c5ed0252794.json',
    );
    expect(
      CacheManager.contentFileNameFor('café ☕ 😀'),
      'cb63d0c89142f7b4.json',
    );
  });
}
