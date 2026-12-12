import 'dart:math';

import 'package:dal_commons/commons.dart';

String? pickPreferredServer({
  List<PreferredServers>? servers,
  String? strategy,
  int? maxLoad,
  Random? random,
}) {
  final rnd = random ?? Random();
  final chosen = strategy ?? 'random';
  if (servers == null || servers.isEmpty) return null;
  if (chosen.equals('random')) {
    return servers.elementAt(rnd.nextInt(servers.length)).url;
  }
  if (chosen.equals('load')) {
    servers.sort((a, b) => (a.load ?? 0) - (b.load ?? 0));
    return servers.first.url;
  }
  if (chosen.equals('max_load_random')) {
    final available =
        servers.where((e) => (e.load ?? 0) <= (maxLoad ?? 0)).toList();
    if (available.isEmpty) return null;
    return available[rnd.nextInt(available.length)].url;
  }
  return null;
}
