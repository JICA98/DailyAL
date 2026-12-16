class PlannedAlert {
  final int index;
  final int episode;
  final DateTime date;

  const PlannedAlert(this.index, this.episode, this.date);
}

class AiringEpisode {
  final int episode;
  final DateTime date;

  const AiringEpisode(this.episode, this.date);
}

/// Plans up to [horizon] alerts starting at [nextEpisode]. An episode listed
/// in [known] uses its real air time; any other is placed a week after the
/// closest earlier episode whose time is known.
List<PlannedAlert> planEpisodeAlerts({
  required int nextEpisode,
  required DateTime nextAirDate,
  required DateTime now,
  int? totalEpisodes,
  int horizon = 4,
  List<AiringEpisode> known = const [],
}) {
  final knownDates = {for (final k in known) k.episode: k.date};
  final alerts = <PlannedAlert>[];
  var anchorEpisode = nextEpisode;
  var anchorDate = nextAirDate;
  for (var i = 0; i < horizon; i++) {
    final episode = nextEpisode + i;
    if (totalEpisodes != null && totalEpisodes > 0 && episode > totalEpisodes) {
      break;
    }
    final real = knownDates[episode];
    if (real != null) {
      anchorEpisode = episode;
      anchorDate = real;
    }
    final date = real ??
        anchorDate.add(Duration(days: 7 * (episode - anchorEpisode)));
    if (date.isBefore(now)) continue;
    alerts.add(PlannedAlert(i, episode, date));
  }
  return alerts;
}

/// Slots that a plan does not use. An alert left in such a slot by an earlier
/// run is out of date and has to be cancelled, or it fires twice.
List<int> staleAlertSlots(List<PlannedAlert> alerts, {int horizon = 4}) {
  final used = alerts.map((a) => a.index).toSet();
  return [
    for (var i = 0; i < horizon; i++)
      if (!used.contains(i)) i,
  ];
}

bool wantsEpisodeAlerts(
  String? status, {
  required bool onWatching,
  required bool onPlanToWatch,
}) {
  switch (status) {
    case 'watching':
      return onWatching;
    case 'plan_to_watch':
      return onPlanToWatch;
    default:
      return false;
  }
}

/// Scheduled episode alerts use ids of the form `serviceId * 1000000 + ...`.
bool isEpisodeAlertId(int id, {int serviceId = 21}) =>
    id ~/ 1000000 == serviceId;
