import 'dart:convert';

import 'package:dailyanimelist/api/autocomplete_loader.dart';
import 'package:dailyanimelist/cache/cachemanager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sevenDays = 60 * 60 * 24 * 7;

Future<String?> _cached() => CacheManager.instance
    .getValueForServiceAutoExpire('autocomplete', 'anime', _sevenDays);

Future<List<dynamic>?> _load(http.Response Function() respond) async {
  final result = await http.runWithClient(
    () => AutoCompleteLoader.load(
      baseUrl: () async => 'https://example.test',
      headers: () => {},
    ),
    () => MockClient((_) async => respond()),
  );
  await Future<void>.delayed(Duration.zero);
  return result;
}

void main() {
  final validBody = jsonEncode([
    {'title': 'Naruto', 'synonyms': 'Naruto Shippuden'},
  ]);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CacheManager.pref = null;
  });

  test('a failed response is not cached', () async {
    final result = await _load(() => http.Response('Service Unavailable', 503));

    expect(result, isNull);
    expect(await _cached(), isNull);
  });

  test('a successful response is cached and returned', () async {
    final result = await _load(() => http.Response(validBody, 200));

    expect(result, hasLength(1));
    expect(await _cached(), validBody);
  });

  test('an unusable cached value is replaced by a fresh download', () async {
    await CacheManager.instance.setValueForServiceAutoExpireIn(
        'autocomplete', 'anime', 'Service Unavailable');
    await Future<void>.delayed(Duration.zero);

    final result = await _load(() => http.Response(validBody, 200));

    expect(result, hasLength(1));
    expect(await _cached(), validBody);
  });
}
