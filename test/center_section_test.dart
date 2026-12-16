import 'package:dailyanimelist/util/center_section.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Bounds = ({double top, double bottom});

int _index(List<_Bounds?> sections,
    {double viewBottom = 1000, double viewCenter = 500, List<int>? asked}) {
  return centerSectionIndex(
    count: sections.length,
    viewBottom: viewBottom,
    viewCenter: viewCenter,
    boundsAt: (i) {
      asked?.add(i);
      return sections[i];
    },
  );
}

void main() {
  test('returns the section that contains the view center', () {
    final sections = <_Bounds?>[
      (top: -300, bottom: 100),
      (top: 100, bottom: 700),
      (top: 700, bottom: 1500),
    ];

    expect(_index(sections), 1);
  });

  test('skips sections that are not built', () {
    final sections = <_Bounds?>[
      null,
      null,
      (top: 400, bottom: 900),
    ];

    expect(_index(sections), 2);
  });

  test('stops looking once a section starts below the view', () {
    final asked = <int>[];
    final sections = <_Bounds?>[
      (top: 1200, bottom: 1500),
      (top: 1500, bottom: 1800),
      (top: 1800, bottom: 2100),
    ];

    expect(_index(sections, asked: asked), 0);
    expect(asked, [0]);
  });

  test('falls back to the first section when nothing is centered', () {
    expect(_index(<_Bounds?>[null, null, null]), 0);
    expect(_index(<_Bounds?>[]), 0);
  });
}
