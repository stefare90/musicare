import 'package:flutter/foundation.dart';
import 'package:music_are/core/log/app_log.dart';

void installAppLogErrorHandlers() {
  final sink = AppLog.instance;

  final previousFlutterHandler = FlutterError.onError;
  FlutterError.onError = (details) {
    sink.error(
      AppLogArea.ui,
      'Unhandled framework error',
      error: details.exception,
      stack: details.stack,
    );
    previousFlutterHandler?.call(details);
  };

  final previousPlatformHandler = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    sink.error(
      AppLogArea.ui,
      'Unhandled platform error',
      error: error,
      stack: stack,
    );
    return previousPlatformHandler?.call(error, stack) ?? false;
  };
}
