import 'dart:math';

import 'package:dailyanimelist/api/server_selection.dart';
import 'package:dal_commons/commons.dart';
import 'package:flutter_test/flutter_test.dart';

PreferredServers _server(String url, int load) =>
    PreferredServers(url: url, load: load);

void main() {
  test('returns nothing when there are no servers', () {
    expect(pickPreferredServer(servers: null, strategy: 'random'), isNull);
    expect(pickPreferredServer(servers: [], strategy: 'load'), isNull);
  });

  test('random picks one of the servers', () {
    final servers = [_server('a', 1), _server('b', 2)];

    final picked = pickPreferredServer(servers: servers, strategy: 'random');

    expect(['a', 'b'], contains(picked));
  });

  test('load picks the least loaded server', () {
    final servers = [_server('busy', 90), _server('idle', 3)];

    expect(pickPreferredServer(servers: servers, strategy: 'load'), 'idle');
  });

  test('max_load_random only picks servers within the load limit', () {
    final servers = [_server('ok', 5), _server('overloaded', 50)];

    for (var seed = 0; seed < 20; seed++) {
      final picked = pickPreferredServer(
        servers: servers,
        strategy: 'max_load_random',
        maxLoad: 20,
        random: Random(seed),
      );
      expect(picked, 'ok');
    }
  });

  test('max_load_random returns nothing when every server is overloaded', () {
    final servers = [_server('a', 50), _server('b', 70)];

    final picked = pickPreferredServer(
      servers: servers,
      strategy: 'max_load_random',
      maxLoad: 20,
    );

    expect(picked, isNull);
  });
}
