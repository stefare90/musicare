import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/log/log_report.dart';
import 'package:music_are/features/settings/presentation/pages/logs_page.dart';
import 'package:music_are/features/settings/presentation/widgets/logs/log_entry_tile.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLog log;
  late List<MethodCall> platformCalls;

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'MusicAre',
      packageName: 'com.musicare.app',
      version: '1.2.3',
      buildNumber: '7',
      buildSignature: '',
    );
    log = AppLog.instance;
    log.clear();
    platformCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          platformCalls.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LogsPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  String copiedText() {
    final call = platformCalls
        .where((call) => call.method == 'Clipboard.setData')
        .single;
    final arguments = call.arguments as Map<Object?, Object?>;
    return arguments['text']! as String;
  }

  IconButton iconButton(WidgetTester tester, IconData icon) =>
      tester.widget<IconButton>(find.widgetWithIcon(IconButton, icon));

  testWidgets('shows an empty state with the actions disabled', (tester) async {
    await pumpPage(tester);

    expect(find.text('Logs'), findsOneWidget);
    expect(find.text('No events yet'), findsOneWidget);
    expect(find.byType(LogEntryTile), findsNothing);
    expect(iconButton(tester, Icons.copy_rounded).onPressed, isNull);
    expect(iconButton(tester, Icons.delete_outline_rounded).onPressed, isNull);
  });

  testWidgets('lists the entries with their detail', (tester) async {
    log.info(AppLogArea.ui, 'first');
    log.warn(
      AppLogArea.audio,
      'second',
      error: 'AudioTransportException(transport_error): offline',
      stack: StackTrace.fromString('#0  somewhere\n#1  later'),
    );
    log.error(AppLogArea.player, 'third');

    await pumpPage(tester);

    expect(find.byType(LogEntryTile), findsNWidgets(3));
    expect(find.text('first'), findsOneWidget);
    expect(find.text('second'), findsOneWidget);
    expect(
      find.text('AudioTransportException(transport_error): offline'),
      findsOneWidget,
    );
    expect(find.text('#0  somewhere'), findsOneWidget);
    expect(find.text('third'), findsOneWidget);
  });

  testWidgets('shows every buffered entry', (tester) async {
    for (var i = 0; i < 12; i++) {
      log.info(AppLogArea.ui, 'entry $i');
    }

    await pumpPage(tester);

    expect(find.byType(LogEntryTile), findsNWidgets(12));
    expect(find.text('entry 0'), findsOneWidget);
    expect(find.text('entry 11'), findsOneWidget);
  });

  testWidgets('truncates long lines in the list', (tester) async {
    log.error(
      AppLogArea.player,
      'm' * 400,
      error: 'StreamResolutionException(transport_error): ${'x' * 400}',
    );

    await pumpPage(tester);

    for (final marker in ['mmmm', 'xxxx']) {
      final line = tester.widget<Text>(find.textContaining(marker * 12)).data!;
      expect(line.length, logMaxLineLength);
      expect(line, endsWith('…'));
    }
  });

  testWidgets('refresh rereads the buffer', (tester) async {
    await pumpPage(tester);
    expect(find.byType(LogEntryTile), findsNothing);

    log.info(AppLogArea.ui, 'added later');
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();

    expect(find.byType(LogEntryTile), findsOneWidget);
    expect(find.text('added later'), findsOneWidget);
  });

  testWidgets('copies the whole log to the clipboard', (tester) async {
    log.info(AppLogArea.ui, 'first');
    log.error(
      AppLogArea.player,
      'second',
      error: 'StreamResolutionException(transport_error): no stream',
    );
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Copy'));
    await tester.pumpAndSettle();

    final text = copiedText();
    expect(text, startsWith('MusicAre 1.2.3 (7) · linux'));
    expect(text, contains('first'));
    expect(text, contains('second'));
    expect(
      text,
      contains('StreamResolutionException(transport_error): no stream'),
    );
    expect(text, isNot(contains('PLUGIN')));
    expect(text, isNot(contains('SUBSYSTEMS')));
    expect(find.text('Copied'), findsOneWidget);
  });

  testWidgets('clears the log only after the confirmation', (tester) async {
    log.info(AppLogArea.ui, 'first');
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Clear log?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(LogEntryTile), findsOneWidget);
    expect(log.snapshot(), hasLength(1));

    await tester.tap(find.byTooltip('Clear'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Clear'));
    await tester.pumpAndSettle();

    expect(find.byType(LogEntryTile), findsNothing);
    expect(find.text('No events yet'), findsOneWidget);
    expect(log.snapshot(), isEmpty);
  });
}
