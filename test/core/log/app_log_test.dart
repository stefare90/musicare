import 'package:flutter_test/flutter_test.dart';
import 'package:music_are/core/log/app_log.dart';

void main() {
  final at = DateTime.utc(2026, 12, 2, 12);

  AppLog newLog({int capacity = 2000}) =>
      AppLog(capacity: capacity, now: () => at);

  group('buffer', () {
    test('keeps the newest 2000 entries and drops the oldest', () {
      final log = newLog();
      for (var i = 0; i < 2001; i++) {
        log.info(AppLogArea.ui, 'entry $i');
      }

      final entries = log.snapshot();
      expect(entries, hasLength(2000));
      expect(entries.first.message, 'entry 2000');
      expect(entries.last.message, 'entry 1');
      expect(entries.map((entry) => entry.message), isNot(contains('entry 0')));
    });

    test('orders newest first even when timestamps are identical', () {
      final log = newLog();
      log.info(AppLogArea.ui, 'first');
      log.info(AppLogArea.ui, 'second');
      log.info(AppLogArea.ui, 'third');

      expect(log.snapshot().map((entry) => entry.message), [
        'third',
        'second',
        'first',
      ]);
      expect(
        log.snapshot().first.sequence,
        greaterThan(log.snapshot().last.sequence),
      );
    });

    test('records level, area, timestamp and optional details', () {
      final log = newLog();
      final stack = StackTrace.fromString('at somewhere');

      log.warn(
        AppLogArea.audio,
        'stream failed',
        error: StateError('boom'),
        stack: stack,
      );

      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.warn);
      expect(entry.area, AppLogArea.audio);
      expect(entry.at, at);
      expect(entry.error, 'Bad state: boom');
      expect(entry.stack, 'at somewhere');
    });

    test('each helper records its level', () {
      final log = newLog();
      log.debug(AppLogArea.plugin, 'debug');
      log.info(AppLogArea.plugin, 'info');
      log.warn(AppLogArea.plugin, 'warn');
      log.error(AppLogArea.plugin, 'error');

      expect(log.snapshot().map((entry) => entry.level), [
        AppLogLevel.error,
        AppLogLevel.warn,
        AppLogLevel.info,
        AppLogLevel.debug,
      ]);
    });

    test('filters by area', () {
      final log = newLog();
      log.info(AppLogArea.ui, 'ui info');
      log.error(AppLogArea.player, 'player error');
      log.warn(AppLogArea.player, 'player warn');
      log.debug(AppLogArea.player, 'player debug');

      expect(
        log.snapshot(area: AppLogArea.player).map((entry) => entry.message),
        ['player debug', 'player warn', 'player error'],
      );
    });

    test('filters by minimum level', () {
      final log = newLog();
      log.info(AppLogArea.ui, 'ui info');
      log.error(AppLogArea.player, 'player error');
      log.warn(AppLogArea.player, 'player warn');
      log.debug(AppLogArea.player, 'player debug');

      expect(
        log.snapshot(minLevel: AppLogLevel.warn).map((entry) => entry.message),
        ['player warn', 'player error'],
      );
      expect(
        log.snapshot(minLevel: AppLogLevel.error).map((entry) => entry.message),
        ['player error'],
      );
    });

    test('snapshot is an immutable view', () {
      final log = newLog();
      log.info(AppLogArea.ui, 'entry');
      final entries = log.snapshot();

      expect(
        () => entries.add(
          AppLogEntry(
            sequence: 99,
            at: at,
            level: AppLogLevel.info,
            area: AppLogArea.ui,
            message: 'injected',
          ),
        ),
        throwsUnsupportedError,
      );
    });

    test('rejects a capacity below one', () {
      expect(() => AppLog(capacity: 0), throwsArgumentError);
    });
  });

  group('redaction', () {
    const token = 'sb-a1b2c3d4e5f6g7h8i9j0';
    const jwt =
        'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJhYmMiLCJpYXQiOjE3Nn0.c2lnbmF0dXJl';

    String? messageOf(AppLog log) => log.snapshot().single.message;

    void expectRedacted(String? text, Iterable<String> secrets) {
      expect(text, isNotNull);
      for (final secret in secrets) {
        expect(text, isNot(contains(secret)));
      }
      expect(text, contains('***'));
    }

    test('redacts an Authorization header', () {
      final log = newLog();
      log.error(
        AppLogArea.auth,
        'request failed: Authorization: Bearer $token',
      );
      expectRedacted(messageOf(log), [token]);
    });

    test('redacts a quoted Authorization header', () {
      final log = newLog();
      log.error(
        AppLogArea.auth,
        'payload {"Authorization": "Bearer $token", "title": "x"}',
      );

      final text = messageOf(log);
      expectRedacted(text, [token]);
      expect(text, contains('"title": "x"'));
    });

    test('redacts other authorization schemes', () {
      final log = newLog();
      log.error(AppLogArea.auth, 'Authorization: Basic dXNlcjpwYXNzd29yZA==');
      expectRedacted(messageOf(log), ['dXNlcjpwYXNzd29yZA==']);
    });

    test('redacts a bare bearer token', () {
      final log = newLog();
      log.error(AppLogArea.auth, 'sent Bearer $token to the provider');
      expectRedacted(messageOf(log), [token]);
    });

    test('redacts token assignments in every shape', () {
      final log = newLog();
      log.info(AppLogArea.auth, 'token=$token');
      log.info(AppLogArea.auth, '"token": "$token"');
      log.info(AppLogArea.auth, "'token': '$token'");
      log.info(AppLogArea.auth, 'access_token=$token');

      for (final entry in log.snapshot()) {
        expectRedacted(entry.message, [token]);
      }
    });

    test('redacts a bare JWT', () {
      final log = newLog();
      log.warn(AppLogArea.auth, 'rejected $jwt');
      expectRedacted(messageOf(log), [jwt]);
    });

    test('no token survives in message, error or stack', () {
      final log = newLog();
      log.error(
        AppLogArea.auth,
        'sign-in failed for token=$token',
        error: 'Authorization: Bearer $token',
        stack: StackTrace.fromString('at auth($jwt)'),
      );

      final entry = log.snapshot().single;
      expectRedacted(entry.message, [token, jwt]);
      expectRedacted(entry.error, [token, jwt]);
      expectRedacted(entry.stack, [token, jwt]);
    });
  });

  group('clear', () {
    test('empties the snapshot and keeps the buffer usable', () {
      final log = newLog();
      log.info(AppLogArea.ui, 'first');
      log.warn(AppLogArea.audio, 'second');

      log.clear();

      expect(log.snapshot(), isEmpty);

      log.info(AppLogArea.metadata, 'third');
      expect(log.snapshot().single.message, 'third');
      expect(log.snapshot().single.sequence, greaterThan(2));
    });
  });

  group('redact', () {
    test('applies the same redaction to an assembled text', () {
      final redacted = AppLog.redact(
        'Authorization: Bearer abc123\ntoken=secret\nsee eyJhbGciOi.eyJzdWIi.c2ln',
      );

      expect(redacted, isNot(contains('secret')));
      expect(redacted, isNot(contains('abc123')));
      expect(redacted, isNot(contains('eyJhbGciOi')));
      expect(redacted, contains('***'));
    });
  });

  group('truncation', () {
    test('truncates message and error to 2 KB and stack to 4 KB', () {
      final log = newLog();
      log.error(
        AppLogArea.ui,
        'm' * 5000,
        error: 'e' * 5000,
        stack: StackTrace.fromString('s' * 10000),
      );

      final entry = log.snapshot().single;
      expect(entry.message.length, AppLog.maxFieldLength);
      expect(entry.error?.length, AppLog.maxFieldLength);
      expect(entry.stack?.length, AppLog.maxStackLength);
    });

    test('redacts before truncating so a cut token cannot survive', () {
      final log = newLog();
      final longToken = 'x' * 3000;
      log.error(AppLogArea.auth, 'token=$longToken');

      final entry = log.snapshot().single;
      expect(entry.message, 'token=***');
      expect(entry.message.length, lessThanOrEqualTo(AppLog.maxFieldLength));
    });
  });
}
