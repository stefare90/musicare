import 'package:flutter_test/flutter_test.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/log/log_report.dart';

void main() {
  final at = DateTime(2026, 12, 2, 12);

  AppLogEntry entry({
    int sequence = 1,
    DateTime? entryAt,
    AppLogLevel level = AppLogLevel.error,
    AppLogArea area = AppLogArea.player,
    String message = 'boom',
    String? error,
    String? stack,
  }) => AppLogEntry(
    sequence: sequence,
    at: entryAt ?? at.add(const Duration(seconds: 1)),
    level: level,
    area: area,
    message: message,
    error: error,
    stack: stack,
  );

  String report({
    String appVersion = '1.1.1',
    String buildNumber = '15',
    List<AppLogEntry> entries = const [],
  }) => buildLogReport(
    appVersion: appVersion,
    buildNumber: buildNumber,
    operatingSystem: 'android',
    operatingSystemVersion: '15',
    at: at,
    entries: entries,
  );

  test('renders the header and the entries', () {
    final text = report(
      entries: [
        entry(
          message: 'Stream resolution failed',
          error: 'StreamResolutionException(transport_error): no stream',
          stack: '#0  PlayerService.load (package:x)\n#1  main',
        ),
        entry(
          sequence: 2,
          entryAt: at.add(const Duration(seconds: 2)),
          level: AppLogLevel.info,
          area: AppLogArea.plugin,
          message: 'Plugin loaded',
        ),
      ],
    );

    expect(
      text,
      'MusicAre 1.1.1 (15) · android 15\n'
      '2026-12-02 12:00:00\n'
      '\n'
      '12:00:01 error player  Stream resolution failed\n'
      '   StreamResolutionException(transport_error): no stream\n'
      '   #0  PlayerService.load (package:x)\n'
      '12:00:02 info plugin  Plugin loaded',
    );
  });

  test('writes (no events) for an empty buffer', () {
    final text = report();

    expect(text, endsWith('(no events)'));
    expect(text.split('\n'), hasLength(4));
  });

  test('copies every buffered entry', () {
    final entries = [
      for (var i = 0; i < 120; i++) entry(sequence: i + 1, message: 'boom $i'),
    ];

    final text = report(entries: entries);
    final lines = text.split('\n').where((line) => line.contains('boom '));

    expect(lines, hasLength(120));
    expect(text, contains('boom 119'));
  });

  test('truncates a long line to the limit', () {
    final line = truncateLogLine('x' * 400);

    expect(line.length, logMaxLineLength);
    expect(line, endsWith('…'));
  });

  test('truncates every line', () {
    final text = report(entries: [entry(message: 'x' * 400)]);

    for (final line in text.split('\n')) {
      expect(line.length, lessThanOrEqualTo(logMaxLineLength));
    }
    expect(text, contains('…'));
  });

  test('redacts the assembled text, not only the buffered entries', () {
    final text = report(
      entries: [
        entry(message: 'sent Bearer eyJhbGciOi.eyJzdWIi.c2ln token=abc123'),
      ],
    );

    expect(text, isNot(contains('abc123')));
    expect(text, isNot(contains('eyJhbGciOi')));
    expect(text, contains('token=***'));
  });

  test('shows the error when no stack was kept', () {
    final text = report(
      entries: [entry(message: 'save failed', error: 'Bad state: boom')],
    );

    expect(text, contains('   Bad state: boom'));
  });

  test('shows the error and the first stack line together', () {
    final text = report(
      entries: [
        entry(
          message: 'save failed',
          error: 'Bad state: boom',
          stack: '   \n  #0  first  \n#1 second',
        ),
      ],
    );

    expect(text, contains('   Bad state: boom'));
    expect(text, contains('   #0  first'));
    expect(text, isNot(contains('#1 second')));
  });

  test('does not repeat a line that is both error and stack', () {
    final text = report(
      entries: [
        entry(
          message: 'save failed',
          error: '#0  same line',
          stack: '#0  same line\n#1  next',
        ),
      ],
    );

    expect(
      text.split('\n').where((line) => line.contains('#0  same line')),
      hasLength(1),
    );
  });

  test('handles entries without a detail', () {
    final onlyMessage = entry(message: 'only message');

    expect(report(entries: [onlyMessage]), contains('only message'));
    expect(logErrorLine(onlyMessage), isNull);
    expect(logStackLine(onlyMessage), isNull);
  });
}
