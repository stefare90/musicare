import 'dart:collection';

enum AppLogLevel { debug, info, warn, error }

enum AppLogArea { runtime, plugin, auth, metadata, audio, lyrics, player, update, ui }

class AppLogEntry {
  const AppLogEntry({
    required this.sequence,
    required this.at,
    required this.level,
    required this.area,
    required this.message,
    this.error,
    this.stack,
  });

  final int sequence;
  final DateTime at;
  final AppLogLevel level;
  final AppLogArea area;
  final String message;
  final String? error;
  final String? stack;
}

class AppLog {
  AppLog({this.capacity = 2000, DateTime Function()? now})
    : _now = now ?? DateTime.now {
    if (capacity < 1) {
      throw ArgumentError.value(capacity, 'capacity', 'must be at least 1');
    }
  }

  static final AppLog instance = AppLog();

  static const int maxFieldLength = 2048;
  static const int maxStackLength = 4096;

  static final RegExp _authorization = RegExp(
    r'''(authorization["']?\s*[:=]\s*)(["']?)[^\r\n"',;}]+''',
    caseSensitive: false,
  );
  static final RegExp _tokenAssignment = RegExp(
    r'''((?:[A-Za-z0-9_]*token)["']?\s*[:=]\s*)(["']?)[^"'\s,;&}\]]+''',
    caseSensitive: false,
  );
  static final RegExp _bearer = RegExp(r'([Bb]earer\s+)[A-Za-z0-9._~+/=-]+');
  static final RegExp _jwt = RegExp(
    r'\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]*',
  );

  final int capacity;
  final DateTime Function() _now;
  final ListQueue<AppLogEntry> _entries = ListQueue<AppLogEntry>();
  int _sequence = 0;

  void debug(
    AppLogArea area,
    String message, {
    Object? error,
    StackTrace? stack,
  }) => _add(AppLogLevel.debug, area, message, error, stack);

  void info(
    AppLogArea area,
    String message, {
    Object? error,
    StackTrace? stack,
  }) => _add(AppLogLevel.info, area, message, error, stack);

  void warn(
    AppLogArea area,
    String message, {
    Object? error,
    StackTrace? stack,
  }) => _add(AppLogLevel.warn, area, message, error, stack);

  void error(
    AppLogArea area,
    String message, {
    Object? error,
    StackTrace? stack,
  }) => _add(AppLogLevel.error, area, message, error, stack);

  List<AppLogEntry> snapshot({AppLogArea? area, AppLogLevel? minLevel}) {
    final minimum = minLevel?.index ?? 0;
    final filtered = _entries
        .where(
          (entry) =>
              (area == null || entry.area == area) &&
              entry.level.index >= minimum,
        )
        .toList()
        .reversed;
    return List<AppLogEntry>.unmodifiable(filtered);
  }

  void _add(
    AppLogLevel level,
    AppLogArea area,
    String message,
    Object? error,
    StackTrace? stack,
  ) {
    final entry = AppLogEntry(
      sequence: ++_sequence,
      at: _now(),
      level: level,
      area: area,
      message: _sanitize(message, maxFieldLength),
      error: error == null ? null : _sanitize(error, maxFieldLength),
      stack: stack == null ? null : _sanitize(stack, maxStackLength),
    );
    if (_entries.length == capacity) _entries.removeFirst();
    _entries.add(entry);
  }

  void clear() {
    _entries.clear();
  }

  static String redact(String text) => _redact(text);

  static String _sanitize(Object value, int maxLength) {
    final redacted = _redact(_text(value));
    if (redacted.length <= maxLength) return redacted;
    return redacted.substring(0, maxLength);
  }

  static String _text(Object value) {
    try {
      return value.toString();
    } catch (_) {
      return '<unprintable ${value.runtimeType}>';
    }
  }

  static String _redact(String text) {
    return text
        .replaceAllMapped(
          _authorization,
          (match) => '${match[1]}${match[2]}***',
        )
        .replaceAllMapped(
          _tokenAssignment,
          (match) => '${match[1]}${match[2]}***',
        )
        .replaceAllMapped(_bearer, (match) => '${match[1]}***')
        .replaceAll(_jwt, '***');
  }
}
