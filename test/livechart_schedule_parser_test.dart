import 'package:dal_commons/dal_commons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;

const _newCard = '''
<div class="lc-anime-card-abs lc-anime-details-card lcm3-card">
  <div class="lc-anime-poster-overlay-host lc-anime-details-card__poster-overlays">
    <a class="lc-anime-poster-overlay-host__overlay lc-anime-details-card__poster-overlays__release-state"
       href="/anime/13226/schedules/16410">
      <div class="mb-2dp"><strong>EP12</strong> · TV (JP)</div>
      <time data-controller="countdown" data-timestamp="1797602400"
            class="lc-text-countdown">~d ~~h ~~m ~~s</time>
    </a>
  </div>
  <div class="lc-anime-details-card__footer">
    <div class="lc-anime-details-card__footer__icon-group inline-flex">
      <a href="https://example.test/site" class="website lc-anime-details-card__footer__icon shrink-0"></a>
      <a href="https://myanimelist.net/anime/61987" class="mal logo lc-anime-details-card__footer__icon shrink-0"></a>
    </div>
  </div>
</div>''';

const _finishedCard = '''
<div class="lc-anime-card-abs lc-anime-details-card lcm3-card">
  <div class="lc-anime-details-card__footer">
    <div class="lc-anime-details-card__footer__icon-group">
      <a href="https://myanimelist.net/anime/555" class="mal logo lc-anime-details-card__footer__icon"></a>
    </div>
  </div>
</div>''';

const _oldCard = '''
<div class="anime-card">
  <div class="episode-countdown"><time data-timestamp="1700000000">x</time></div>
  <div class="release-schedule-info">EP5 · TV</div>
  <div class="related-links">
    <a class="mal-icon" href="https://myanimelist.net/anime/777"></a>
  </div>
</div>''';

List parse(String source) =>
    HtmlParsers.parseLiveChartSchedule(html_parser.parse(source)) as List;

void main() {
  test('reads the current LiveChart card layout', () {
    final result = parse('<html><body>$_newCard</body></html>');

    expect(result, hasLength(1));
    expect(result.single['timestamp'], 1797602400);
    expect(result.single['episode'], 12);
    final links = result.single['relatedLinks'] as Map;
    expect(links['mal'], 'https://myanimelist.net/anime/61987');
    expect(links['website'], 'https://example.test/site');
  });

  test('skips cards without a countdown', () {
    final result =
        parse('<html><body>$_newCard$_finishedCard</body></html>');

    expect(result, hasLength(1));
  });

  test('still reads the older card layout', () {
    final result = parse('<html><body>$_oldCard</body></html>');

    expect(result, hasLength(1));
    expect(result.single['episode'], 5);
    expect((result.single['relatedLinks'] as Map)['mal'],
        'https://myanimelist.net/anime/777');
  });
}
