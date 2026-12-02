import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/log/app_log_error_hooks.dart';

void main() {
  late FlutterExceptionHandler? flutterHandler;
  late bool Function(Object, StackTrace)? platformHandler;

  setUp(() {
    flutterHandler = FlutterError.onError;
    platformHandler = PlatformDispatcher.instance.onError;
  });

  tearDown(() {
    FlutterError.onError = flutterHandler;
    PlatformDispatcher.instance.onError = platformHandler;
  });

  test('records framework errors and still calls the previous handler', () {
    final log = AppLog();
    final seen = <FlutterErrorDetails>[];
    FlutterError.onError = seen.add;

    installAppLogErrorHandlers(log: log);
    final details = FlutterErrorDetails(exception: StateError('boom'));
    FlutterError.onError!(details);

    expect(seen, [details]);
    final entry = log.snapshot().single;
    expect(entry.area, AppLogArea.ui);
    expect(entry.level, AppLogLevel.error);
    expect(entry.error, 'Bad state: boom');
  });

  test('records platform errors and keeps the previous result', () {
    final log = AppLog();
    PlatformDispatcher.instance.onError = (error, stack) => true;

    installAppLogErrorHandlers(log: log);
    final handled = PlatformDispatcher.instance.onError!(
      StateError('boom'),
      StackTrace.current,
    );

    expect(handled, isTrue);
    final entry = log.snapshot().single;
    expect(entry.area, AppLogArea.ui);
    expect(entry.error, 'Bad state: boom');
  });

  test('a platform error without a previous handler stays unhandled', () {
    final log = AppLog();
    PlatformDispatcher.instance.onError = null;

    installAppLogErrorHandlers(log: log);
    final handled = PlatformDispatcher.instance.onError!(
      StateError('boom'),
      StackTrace.current,
    );

    expect(handled, isFalse);
    expect(log.snapshot(), hasLength(1));
  });
}
