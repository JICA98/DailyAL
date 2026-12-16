import 'package:dailyanimelist/enums.dart';

int genreIdForSearch(String category, String name) {
  final genres = category == 'anime' ? Mal.animeGenres : Mal.mangaGenres;
  return genres.keys.elementAt(genres.values.toList().indexOf(name));
}
