import 'dart:ui';

import 'package:dailyanimelist/util/window_bounds_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('restores the saved size and position', () async {
    const bounds = Rect.fromLTWH(120, 80, 1280, 900);

    await WindowBoundsStore.save(bounds);

    expect(await WindowBoundsStore.load(), bounds);
  });

  test('returns nothing when nothing was saved', () async {
    expect(await WindowBoundsStore.load(), isNull);
  });

  test('never saves a window smaller than the minimum', () async {
    await WindowBoundsStore.save(const Rect.fromLTWH(0, 0, 300, 200));

    expect(await WindowBoundsStore.load(), isNull);
  });

  test('ignores corrupt or impossible saved values', () async {
    SharedPreferences.setMockInitialValues({
      'window_bounds': ['x', '0', '1000', '800'],
    });
    expect(await WindowBoundsStore.load(), isNull);

    SharedPreferences.setMockInitialValues({
      'window_bounds': ['99999', '0', '1000', '800'],
    });
    expect(await WindowBoundsStore.load(), isNull);
  });
}
