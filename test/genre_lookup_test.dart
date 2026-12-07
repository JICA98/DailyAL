import 'package:dailyanimelist/enums.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:dailyanimelist/util/genre_lookup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() async {
    await S.load(const Locale('en'));
  });

  test('every anime genre maps to its own id', () {
    for (final entry in Mal.animeGenres.entries) {
      expect(genreIdForSearch('anime', entry.value), entry.key,
          reason: entry.value);
    }
  });

  test('every manga genre maps to its own id', () {
    for (final entry in Mal.mangaGenres.entries) {
      expect(genreIdForSearch('manga', entry.value), entry.key,
          reason: entry.value);
    }
  });
}
