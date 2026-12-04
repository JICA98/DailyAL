import 'package:dal_commons/dal_commons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart';

void main() {
  const stackHtml = '''
    <div class="column-item">
      <a href="https://myanimelist.net/stacks/123"></a>
      <div class="detail">
        <div class="title">Cozy shows</div>
        <div class="stat">12 Entries · Dec 3, 2026</div>
      </div>
    </div>''';

  test('a stack keeps the text after the dot as its updated date', () {
    final elements = parse(stackHtml).querySelectorAll('.column-item');

    final stacks = HtmlParsers.interestStackListFromHtml(elements);

    expect(stacks, hasLength(1));
    expect(stacks.single.updatedAt, 'Dec 3, 2026');
    expect(stacks.single.entries, 12);
  });

  test('a stack without a dot has no updated date', () {
    final elements = parse(stackHtml.replaceAll('·', '')).querySelectorAll(
      '.column-item',
    );

    final stacks = HtmlParsers.interestStackListFromHtml(elements);

    expect(stacks.single.updatedAt, isNull);
  });
}
