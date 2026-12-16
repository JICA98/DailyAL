import 'package:dailyanimelist/main.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/util/error/error_reporting.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('uncaught async errors are reported and still shown', () async {
    SharedPreferences.setMockInitialValues({});
    user = User.fromJson({});
    dotenv.loadFromString(envString: 'APP_CONFIG_URL=https://config.test');
    PackageInfo.setMockInitialValues(
      appName: 'test',
      packageName: 'test',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );

    final previousFlutterOnError = FlutterError.onError;
    final previousPresentError = FlutterError.presentError;
    final previousDispatcherOnError = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = previousFlutterOnError;
      FlutterError.presentError = previousPresentError;
      PlatformDispatcher.instance.onError = previousDispatcherOnError;
    });

    final presented = <FlutterErrorDetails>[];
    FlutterError.presentError = presented.add;

    late bool handled;
    await http.runWithClient(() async {
      ErrorReporting.init();
      handled = PlatformDispatcher.instance.onError!(
        StateError('boom'),
        StackTrace.current,
      );
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }, () => MockClient((_) async => http.Response('{}', 200)));

    expect(handled, isTrue);
    expect(presented, hasLength(1));
    expect(presented.single.exception, isA<StateError>());
  });
}
