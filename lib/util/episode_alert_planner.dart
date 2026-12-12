class PlannedAlert {
  final int index;
  final int episode;
  final DateTime date;

  const PlannedAlert(this.index, this.episode, this.date);
}

List<PlannedAlert> planEpisodeAlerts({
  required int nextEpisode,
  required DateTime nextAirDate,
  required DateTime now,
  int? totalEpisodes,
  int horizon = 4,
}) {
  final alerts = <PlannedAlert>[];
  for (var i = 0; i < horizon; i++) {
    final episode = nextEpisode + i;
    if (totalEpisodes != null && totalEpisodes > 0 && episode > totalEpisodes) {
      break;
    }
    final date = nextAirDate.add(Duration(days: 7 * i));
    if (date.isBefore(now)) continue;
    alerts.add(PlannedAlert(i, episode, date));
  }
  return alerts;
}
