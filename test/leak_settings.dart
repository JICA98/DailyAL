import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker/leak_tracker.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

var trackedLeaks = LeakTesting.settings;

get appLeaks => trackedLeaks.withCreationStackTrace();

void failOnLeaksFromApp(Leaks leaks) {
  final fromApp = leaks.notDisposed.where((leak) {
    final stack = leak.context?[ContextKeys.startCallstack]?.toString() ?? '';
    return stack.contains('package:dailyanimelist/');
  }).toList();
  expect(
    fromApp,
    isEmpty,
    reason: fromApp.map((leak) => '${leak.type}: ${leak.context}').join('\n'),
  );
}
