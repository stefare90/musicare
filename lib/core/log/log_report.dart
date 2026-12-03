import 'package:music_are/core/log/app_log.dart';

const int logMaxLineLength = 240;
const String logEmptyReport = '(no events)';

String buildLogReport({
  required String appVersion,
  required String buildNumber,
  required String operatingSystem,
  required String operatingSystemVersion,
  required DateTime at,
  required List<AppLogEntry> entries,
}) {
  final lines = <String>[
    'MusicAre $appVersion ($buildNumber) · '
        '$operatingSystem $operatingSystemVersion',
    formatLogTimestamp(at),
    '',
    if (entries.isEmpty) logEmptyReport else ...entries.expand(_entryLines),
  ];

  final redacted = AppLog.redact(lines.join('\n'));
  return redacted.split('\n').map(truncateLogLine).join('\n');
}

String formatLogTimestamp(DateTime at) =>
    '${at.year.toString().padLeft(4, '0')}-'
    '${at.month.toString().padLeft(2, '0')}-'
    '${at.day.toString().padLeft(2, '0')} '
    '${formatLogClock(at)}';

String formatLogClock(DateTime at) =>
    '${at.hour.toString().padLeft(2, '0')}:'
    '${at.minute.toString().padLeft(2, '0')}:'
    '${at.second.toString().padLeft(2, '0')}';

String? logErrorLine(AppLogEntry entry) {
  final error = entry.error;
  if (error == null) return null;
  final line = _firstLine(error);
  return line.isEmpty ? null : line;
}

String? logStackLine(AppLogEntry entry) {
  final stack = entry.stack;
  if (stack == null) return null;
  final line = _firstLine(stack);
  return line.isEmpty ? null : line;
}

List<String> _entryLines(AppLogEntry entry) {
  final head =
      '${formatLogClock(entry.at)} '
      '${entry.level.name} '
      '${entry.area.name}  '
      '${_singleLine(entry.message)}';
  final errorLine = logErrorLine(entry);
  final stackLine = logStackLine(entry);
  return [
    head,
    if (errorLine != null) '   $errorLine',
    if (stackLine != null && stackLine != errorLine) '   $stackLine',
  ];
}

String _firstLine(String value) => value
    .split('\n')
    .map((line) => line.trim())
    .firstWhere((line) => line.isNotEmpty, orElse: () => '');

String _singleLine(String value) =>
    value.replaceAll(RegExp(r'\s*\r?\n\s*'), ' ').trim();

String truncateLogLine(String line) {
  if (line.length <= logMaxLineLength) return line;
  return '${line.substring(0, logMaxLineLength - 1)}…';
}
