import 'dart:async';

import 'package:dailyanimelist/util/streamutils.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const window = Duration(milliseconds: 500);

  test('emits the first event right away and the last one after the window',
      () {
    fakeAsync((async) {
      final source = StreamController<int>.broadcast();
      final received = <int>[];
      source.stream.throttle(window).listen(received.add);

      source
        ..add(1)
        ..add(2)
        ..add(3);
      async.flushMicrotasks();
      expect(received, [1]);

      async.elapse(window * 2);
      expect(received, [1, 3]);
    });
  });

  test('stops listening to the source when the throttled stream is cancelled',
      () {
    fakeAsync((async) {
      final source = StreamController<int>.broadcast();
      final subscription = source.stream.throttle(window).listen((_) {});
      expect(source.hasListener, isTrue);

      subscription.cancel();
      async.flushMicrotasks();

      expect(source.hasListener, isFalse);
    });
  });
}
