import 'package:dal_commons/dal_commons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart';

const _profileHtml = '''
<html><body>
<h5>Anime (2)</h5>
<div class="fav-slide-block mb12" id="anime_favorites"><div class="fav-slide-outer">
<ul class="fav-slide" data-slide="10">
  <li class="btn-fav" title="Cowboy Bebop">
    <a href="https://myanimelist.net/anime/1/Cowboy_Bebop" class="link bg-center">
      <span class="title fs10">Cowboy Bebop</span>
      <span class="users">TV&middot;1998</span>
      <img src="https://cdn.myanimelist.net/images/spacer.gif" data-src="https://cdn.myanimelist.net/r/140x220/images/anime/4/19644.jpg?s=a" class="image lazyload" alt="Cowboy Bebop">
    </a>
  </li>
  <li class="btn-fav js-color-pc-constant" title="Odd: One &amp; Two">
    <a href="https://myanimelist.net/anime/9/Odd" class="link bg-center">
      <span class="title fs10">Odd: One &amp; Two</span>
      <img src="https://cdn.myanimelist.net/images/spacer.gif" data-src="https://cdn.myanimelist.net/r/140x220/images/anime/1/2.jpg?s=b" class="image lazyload">
    </a>
  </li>
</ul></div></div>
<h5>Manga (1)</h5>
<div class="fav-slide-block mb12" id="manga_favorites"><div class="fav-slide-outer">
<ul class="fav-slide">
  <li class="btn-fav" title="Hajime no Ippo">
    <a href="https://myanimelist.net/manga/7/Hajime_no_Ippo" class="link bg-center">
      <span class="title fs10">Hajime no Ippo</span>
      <span class="users">Manga&middot;1989</span>
      <img src="https://cdn.myanimelist.net/images/spacer.gif" data-src="https://cdn.myanimelist.net/r/140x220/images/manga/2/250313.jpg?s=c" class="image lazyload">
    </a>
  </li>
</ul></div></div>
<h5>Character (1)</h5>
<div class="fav-slide-block mb12" id="character_favorites"><div class="fav-slide-outer">
<ul class="fav-slide">
  <li class="btn-fav" title="Spiegel, Spike">
    <a href="/character/1/Spike_Spiegel" class="link bg-center">
      <span class="title fs10">Spiegel, Spike</span>
      <span class="users">Cowboy Bebop</span>
      <img src="https://cdn.myanimelist.net/images/spacer.gif" data-src="https://cdn.myanimelist.net/r/140x220/images/characters/11/516853.jpg?s=d" class="image lazyload">
    </a>
  </li>
</ul></div></div>
<h5>People (1)</h5>
<div class="fav-slide-block mb12" id="person_favorites"><div class="fav-slide-outer">
<ul class="fav-slide">
  <li class="btn-fav" title="Seki, Tomokazu">
    <a href="/people/1/Tomokazu_Seki" class="link bg-center">
      <span class="title fs10">Seki, Tomokazu</span>
      <img src="https://cdn.myanimelist.net/images/spacer.gif" data-src="https://cdn.myanimelist.net/r/140x220/images/voiceactors/1/85360.jpg?s=e" class="image lazyload">
    </a>
  </li>
</ul></div></div>
</body></html>''';

void main() {
  ExternalUserFavorites parsed(String html) =>
      ExternalUserFavorites.fromJson(HtmlParsers.parseUserFavorites(parse(html)));

  test('anime and manga favorites keep id, title, type, year and picture', () {
    final favs = parsed(_profileHtml);

    expect(favs.anime, hasLength(2));
    final first = favs.anime!.first;
    expect(first.malId, 1);
    expect(first.title, 'Cowboy Bebop');
    expect(first.type, 'TV');
    expect(first.startYear, 1998);
    expect(first.images?.jpg?.imageUrl,
        'https://cdn.myanimelist.net/r/140x220/images/anime/4/19644.jpg?s=a');

    final odd = favs.anime!.last;
    expect(odd.malId, 9);
    expect(odd.title, 'Odd: One & Two');
    expect(odd.type, isNull);
    expect(odd.startYear, isNull);

    expect(favs.manga!.single.malId, 7);
    expect(favs.manga!.single.type, 'Manga');
    expect(favs.manga!.single.startYear, 1989);
  });

  test('character and people favorites use the name and the link id', () {
    final favs = parsed(_profileHtml);

    final character = favs.characters!.single;
    expect(character.malId, 1);
    expect(character.name, 'Spiegel, Spike');
    expect(character.title, isNull);

    final person = favs.people!.single;
    expect(person.malId, 1);
    expect(person.name, 'Seki, Tomokazu');
    expect(person.images?.jpg?.imageUrl, contains('voiceactors/1/85360.jpg'));
  });

  test('a profile without favorites gives empty lists', () {
    final favs = parsed('<html><body><p>nothing</p></body></html>');

    expect(favs.anime ?? [], isEmpty);
    expect(favs.manga ?? [], isEmpty);
    expect(favs.characters ?? [], isEmpty);
    expect(favs.people ?? [], isEmpty);
  });
}
