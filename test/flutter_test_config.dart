import 'dart:async';

import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

import 'leak_settings.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LeakTesting.enable();
  trackedLeaks = LeakTesting.settings.withIgnored(classes: ['User']);
  LeakTesting.settings = LeakTesting.settings.withIgnoredAll();
  LeakTesting.collectedLeaksReporter = failOnLeaksFromApp;
  await testMain();
}
