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

  group('staleAlertSlots', () {
    test('a plan that shrinks near the end leaves the old last slot stale', () {
      final week9 = planEpisodeAlerts(
        nextEpisode: 9,
        nextAirDate: firstAir,
        now: now,
        totalEpisodes: 12,
      );
      final week10 = planEpisodeAlerts(
        nextEpisode: 10,
        nextAirDate: firstAir,
        now: now,
        totalEpisodes: 12,
      );

      expect(staleAlertSlots(week9), isEmpty);
      expect(staleAlertSlots(week10), [3]);
    });

    test('a slot skipped because its time has passed is stale', () {
      final alerts = planEpisodeAlerts(
        nextEpisode: 5,
        nextAirDate: firstAir,
        now: firstAir.add(const Duration(hours: 1)),
      );

      expect(alerts.map((a) => a.index), [1, 2, 3]);
      expect(staleAlertSlots(alerts), [0]);
    });

    test('every slot is stale when nothing is planned', () {
      expect(staleAlertSlots(const []), [0, 1, 2, 3]);
      expect(staleAlertSlots(const [], horizon: 2), [0, 1]);
    });
  });

  group('wantsEpisodeAlerts', () {
    test('follows the status and the matching setting', () {
      bool wants(String? status, bool watching, bool plan) =>
          wantsEpisodeAlerts(
            status,
            onWatching: watching,
            onPlanToWatch: plan,
          );

      expect(wants('watching', true, false), isTrue);
      expect(wants('watching', false, true), isFalse);
      expect(wants('plan_to_watch', false, true), isTrue);
      expect(wants('plan_to_watch', true, false), isFalse);
    });

    test('is false for shows that are not being watched or planned', () {
      for (final status in [null, 'completed', 'dropped', 'on_hold']) {
        expect(wantsEpisodeAlerts(status, onWatching: true, onPlanToWatch: true),
            isFalse);
      }
    });
  });

  group('isEpisodeAlertId', () {
    test('recognizes ids of scheduled episode alerts only', () {
      expect(isEpisodeAlertId(21 * 1000000 + 59088 * 10 + 3), isTrue);
      expect(isEpisodeAlertId(22 * 1000000 + 59088 * 10), isFalse);
      expect(isEpisodeAlertId(21 * 100 + 1234), isFalse);
    });
  });

  group('known air times', () {
    test('an episode with a known time uses it instead of the weekly guess',
        () {
      final delayed = firstAir.add(const Duration(days: 14));
      final alerts = planEpisodeAlerts(
        nextEpisode: 5,
        nextAirDate: firstAir,
        now: now,
        known: [AiringEpisode(5, firstAir), AiringEpisode(6, delayed)],
      );

      expect(alerts[0].date, firstAir);
      expect(alerts[1].date, delayed);
    });

    test('episodes after the last known one follow it by a week', () {
      final delayed = firstAir.add(const Duration(days: 14));
      final alerts = planEpisodeAlerts(
        nextEpisode: 5,
        nextAirDate: firstAir,
        now: now,
        known: [AiringEpisode(5, firstAir), AiringEpisode(6, delayed)],
      );

      expect(alerts[2].date, delayed.add(const Duration(days: 7)));
      expect(alerts[3].date, delayed.add(const Duration(days: 14)));
    });

    test('known times past the last episode are ignored', () {
      final alerts = planEpisodeAlerts(
        nextEpisode: 11,
        nextAirDate: firstAir,
        now: now,
        totalEpisodes: 12,
        known: [AiringEpisode(13, firstAir.add(const Duration(days: 7)))],
      );

      expect(alerts.map((a) => a.episode), [11, 12]);
    });
  });
}
