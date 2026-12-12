import 'package:dailyanimelist/util/episode_alert_planner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 1, 1);
  final firstAir = DateTime.utc(2026, 1, 3, 15);

  test('plans the next episodes one week apart with their own numbers', () {
    final alerts = planEpisodeAlerts(
      nextEpisode: 5,
      nextAirDate: firstAir,
      now: now,
    );

    expect(alerts.map((a) => a.episode), [5, 6, 7, 8]);
    expect(alerts.map((a) => a.index), [0, 1, 2, 3]);
    expect(alerts[1].date.difference(alerts[0].date), const Duration(days: 7));
  });

  test('never plans past the last episode of the show', () {
    final alerts = planEpisodeAlerts(
      nextEpisode: 11,
      nextAirDate: firstAir,
      now: now,
      totalEpisodes: 12,
    );

    expect(alerts.map((a) => a.episode), [11, 12]);
  });

  test('plans nothing once every episode has aired', () {
    final alerts = planEpisodeAlerts(
      nextEpisode: 13,
      nextAirDate: firstAir,
      now: now,
      totalEpisodes: 12,
    );

    expect(alerts, isEmpty);
  });

  test('treats an unknown episode count as open ended but bounded', () {
    for (final total in [null, 0]) {
      final alerts = planEpisodeAlerts(
        nextEpisode: 1,
        nextAirDate: firstAir,
        now: now,
        totalEpisodes: total,
      );
      expect(alerts, hasLength(4));
    }
  });

  test('skips alerts whose time has already passed', () {
    final alerts = planEpisodeAlerts(
      nextEpisode: 5,
      nextAirDate: firstAir,
      now: firstAir.add(const Duration(days: 8)),
    );

    expect(alerts.map((a) => a.episode), [7, 8]);
  });
}
