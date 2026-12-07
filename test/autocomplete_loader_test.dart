import 'dart:convert';
import 'dart:io';

import 'package:dailyanimelist/api/autocomplete_loader.dart';
import 'package:dailyanimelist/cache/cachemanager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _legacyKey = 'autocomplete - anime';

void main() {
  final validBody = jsonEncode([
    {'title': 'Naruto', 'synonyms': 'Naruto Shippuden'},
  ]);
  late Directory dir;
  late File cacheFile;
  var calls = 0;

  Future<List<dynamic>?> load(http.Response Function() respond) async {
    final result = await http.runWithClient(
      () => AutoCompleteLoader.load(
        baseUrl: () async => 'https://example.test',
        headers: () => {},
      ),
      () => MockClient((_) async {
        calls++;
        return respond();
      }),
    );
    await Future<void>.delayed(Duration.zero);
    return result;
  }

  Future<SharedPreferences> prefs() => SharedPreferences.getInstance();

  void useLegacyPrefs(String body, {required int ageSeconds}) {
    final time = DateTime.now()
        .subtract(Duration(seconds: ageSeconds))
        .millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      _legacyKey: jsonEncode({'time': time, 'value': body}),
    });
  }

  setUp(() {
    calls = 0;
    SharedPreferences.setMockInitialValues({});
    CacheManager.pref = null;
    dir = Directory.systemTemp.createTempSync('autocomplete_loader_test');
    cacheFile = File('${dir.path}/autocomplete_anime.json');
    AutoCompleteLoader.directoryProvider = () async => dir;
    addTearDown(() => dir.deleteSync(recursive: true));
  });

  test('a failed response is not cached', () async {
    final result = await load(() => http.Response('Service Unavailable', 503));

    expect(result, isNull);
    expect(cacheFile.existsSync(), isFalse);
  });

  test('a successful response is stored in a file, not in preferences',
      () async {
    final result = await load(() => http.Response(validBody, 200));

    expect(result, hasLength(1));
    expect(cacheFile.readAsStringSync(), validBody);
    expect((await prefs()).getString(_legacyKey), isNull);
  });

  test('a fresh cached file is used without a request', () async {
    cacheFile.writeAsStringSync(validBody);

    final result = await load(() => http.Response('unused', 500));

    expect(result, hasLength(1));
    expect(calls, 0);
  });

  test('an unusable cached file is replaced by a fresh download', () async {
    cacheFile.writeAsStringSync('Service Unavailable');

    final result = await load(() => http.Response(validBody, 200));

    expect(result, hasLength(1));
    expect(cacheFile.readAsStringSync(), validBody);
  });

  test('an expired cached file is downloaded again', () async {
    cacheFile.writeAsStringSync('[]');
    cacheFile.setLastModifiedSync(
        DateTime.now().subtract(const Duration(days: 8)));

    final result = await load(() => http.Response(validBody, 200));

    expect(result, hasLength(1));
    expect(calls, 1);
    expect(cacheFile.readAsStringSync(), validBody);
  });

  test('a fresh value in preferences moves to the file without a request',
      () async {
    useLegacyPrefs(validBody, ageSeconds: 60);

    final result = await load(() => http.Response('unused', 500));

    expect(result, hasLength(1));
    expect(calls, 0);
    expect(cacheFile.readAsStringSync(), validBody);
    expect((await prefs()).getString(_legacyKey), isNull);
  });

  test('an expired value in preferences is removed and downloaded again',
      () async {
    useLegacyPrefs('[]', ageSeconds: 60 * 60 * 24 * 8);

    final result = await load(() => http.Response(validBody, 200));

    expect(result, hasLength(1));
    expect(calls, 1);
    expect(cacheFile.readAsStringSync(), validBody);
    expect((await prefs()).getString(_legacyKey), isNull);
  });
}
