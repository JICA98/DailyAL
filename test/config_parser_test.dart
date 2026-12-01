import 'package:dailyanimelist/api/config_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads a valid config', () {
    final config = parseServersConfig(
      '{"strategy":"random","maxLoad":50,'
      '"preferredServers":[{"url":"http://a/","load":3}],'
      '"featureFlags":{"aireviews":true}}',
    );

    expect(config.strategy, 'random');
    expect(config.maxLoad, 50);
    expect(config.preferredServers!.single.url, 'http://a/');
    expect(config.featureFlags!['aireviews'], isTrue);
  });

  for (final body in ['404: Not Found', '', '<html>oops</html>', '[]', '12']) {
    test('falls back to the default config for "$body"', () {
      final config = parseServersConfig(body);

      expect(config.strategy, 'load');
      expect(config.maxLoad, 20);
      expect(config.preferredServers, isEmpty);
    });
  }
}
