import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_are/core/di/injection.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/features/library/presentation/utils/collection_actions.dart';

import '../../../../helpers/error_presentation_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('logs a failed queue-all', (tester) async {
    await sl.reset();
    sl.registerSingleton<NoticeBus>(NoticeBus());
    registerTestErrorPresentation();
    AppLog.instance.clear();
    addTearDown(() async => sl.reset());
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => CollectionActions.addAllToQueue(
              context,
              loadAll: () async => throw Exception('offline'),
              total: 5,
            ),
            child: const Text('queue'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('queue'));
    await tester.pumpAndSettle();

    final entry = AppLog.instance.snapshot().single;
    expect(entry.area, AppLogArea.metadata);
    expect(entry.level, AppLogLevel.error);
    expect(entry.message, 'Queue all failed');
    expect(entry.error, contains('offline'));
    expect(entry.stack, isNotNull);
  });
}
