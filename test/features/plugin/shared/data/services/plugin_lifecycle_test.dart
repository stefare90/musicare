import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/features/plugin/audio_source/data/services/audio_source_plugin_engine.dart';
import 'package:music_are/features/plugin/audio_source/data/services/audio_source_plugin_lifecycle.dart';
import 'package:music_are/features/plugin/lyrics/data/services/lyrics_plugin_engine.dart';
import 'package:music_are/features/plugin/lyrics/data/services/lyrics_plugin_lifecycle.dart';
import 'package:music_are/features/plugin/metadata/data/services/metadata_plugin_engine.dart';
import 'package:music_are/features/plugin/metadata/data/services/metadata_plugin_lifecycle.dart';
import 'package:music_are/features/plugin/shared/data/exceptions/plugin_exceptions.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:music_are/features/plugin/shared/data/services/plugin_storage.dart';

import '../../../../../helpers/metadata_plugin_test_helpers.dart';

class MockMetadataEngine extends Mock implements MetadataPluginEngine {}

class MockAudioEngine extends Mock implements AudioSourcePluginEngine {}

class MockLyricsEngine extends Mock implements LyricsPluginEngine {}

class MockPluginStorage extends Mock implements PluginStorage {}

void main() {
  setUpAll(() {
    registerFallbackValue(PluginType.metadata);
  });

  final manifest = testPluginManifest();
  late MockPluginStorage storage;
  late AppLog log;

  setUp(() {
    storage = MockPluginStorage();
    log = AppLog.instance;
    log.clear();
    when(
      () => storage.dataDir(any(), any()),
    ).thenAnswer((_) async => Directory('/tmp/plugin-data'));
  });

  group('metadata lifecycle', () {
    late MockMetadataEngine engine;
    late MetadataPluginLifecycle lifecycle;

    setUp(() {
      engine = MockMetadataEngine();
      lifecycle = MetadataPluginLifecycle(engine, storage);
      when(
        () => engine.loadFromDisk(
          codeDir: any(named: 'codeDir'),
          dataDir: any(named: 'dataDir'),
        ),
      ).thenAnswer((_) async {});
      when(() => engine.metadataManifest).thenReturn(manifest);
    });

    test('logs a loaded plugin', () async {
      expect(await lifecycle.load(manifest.id, '/tmp/code'), isNull);

      final entry = log.snapshot().single;
      expect(entry.area, AppLogArea.plugin);
      expect(entry.level, AppLogLevel.info);
      expect(
        entry.message,
        'Metadata plugin loaded (${manifest.id} ${manifest.version})',
      );
    });

    test('logs an incompatible plugin', () async {
      when(
        () => engine.loadFromDisk(
          codeDir: any(named: 'codeDir'),
          dataDir: any(named: 'dataDir'),
        ),
      ).thenThrow(
        IncompatibleSdkVersionException(
          manifest: manifest,
          hostVersion: '9.0.0',
        ),
      );

      final error = await lifecycle.load(manifest.id, '/tmp/code');

      expect(error, isA<IncompatibleSdkVersionException>());
      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.warn);
      expect(
        entry.message,
        'Metadata plugin incompatible (${manifest.id} ${manifest.version})',
      );
    });

    test('logs a failed load with its context', () async {
      when(
        () => engine.loadFromDisk(
          codeDir: any(named: 'codeDir'),
          dataDir: any(named: 'dataDir'),
        ),
      ).thenThrow(Exception('offline'));

      final error = await lifecycle.load(manifest.id, '/tmp/code');

      expect(error, isNotNull);
      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.error);
      expect(entry.message, 'Metadata plugin load failed (${manifest.id})');
      expect(entry.stack, isNotNull);
      expect(entry.error, contains('offline'));
    });
  });

  group('audio lifecycle', () {
    late MockAudioEngine engine;
    late AudioSourcePluginLifecycle lifecycle;

    setUp(() {
      engine = MockAudioEngine();
      lifecycle = AudioSourcePluginLifecycle(engine, storage);
      when(
        () => engine.loadFromDisk(
          codeDir: any(named: 'codeDir'),
          dataDir: any(named: 'dataDir'),
        ),
      ).thenAnswer((_) async {});
      when(() => engine.activeManifest).thenReturn(manifest);
      when(() => engine.activePort).thenReturn(8123);
    });

    test('logs a loaded plugin with its port', () async {
      expect(await lifecycle.load(manifest.id, '/tmp/code'), isNull);

      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.info);
      expect(
        entry.message,
        'Audio source plugin loaded '
        '(${manifest.id} ${manifest.version} on port 8123)',
      );
    });

    test('logs an incompatible plugin', () async {
      when(
        () => engine.loadFromDisk(
          codeDir: any(named: 'codeDir'),
          dataDir: any(named: 'dataDir'),
        ),
      ).thenThrow(
        IncompatibleSdkVersionException(
          manifest: manifest,
          hostVersion: '9.0.0',
        ),
      );

      await lifecycle.load(manifest.id, '/tmp/code');

      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.warn);
      expect(
        entry.message,
        'Audio source plugin incompatible (${manifest.id} ${manifest.version})',
      );
    });

    test('logs a failed load with its context', () async {
      when(
        () => engine.loadFromDisk(
          codeDir: any(named: 'codeDir'),
          dataDir: any(named: 'dataDir'),
        ),
      ).thenThrow(Exception('offline'));

      await lifecycle.load(manifest.id, '/tmp/code');

      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.error);
      expect(entry.message, 'Audio source plugin load failed (${manifest.id})');
      expect(entry.stack, isNotNull);
    });
  });

  group('lyrics lifecycle', () {
    late MockLyricsEngine engine;
    late LyricsPluginLifecycle lifecycle;

    setUp(() {
      engine = MockLyricsEngine();
      lifecycle = LyricsPluginLifecycle(engine, storage);
      when(
        () => engine.loadFromDisk(
          codeDir: any(named: 'codeDir'),
          dataDir: any(named: 'dataDir'),
        ),
      ).thenAnswer((_) async {});
      when(() => engine.activeManifest).thenReturn(manifest);
      when(() => engine.activePort).thenReturn(9767);
    });

    test('logs a loaded plugin with its port', () async {
      expect(await lifecycle.load(manifest.id, '/tmp/code'), isNull);

      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.info);
      expect(
        entry.message,
        'Lyrics plugin loaded '
        '(${manifest.id} ${manifest.version} on port 9767)',
      );
    });

    test('logs an incompatible plugin', () async {
      when(
        () => engine.loadFromDisk(
          codeDir: any(named: 'codeDir'),
          dataDir: any(named: 'dataDir'),
        ),
      ).thenThrow(
        IncompatibleSdkVersionException(
          manifest: manifest,
          hostVersion: '9.0.0',
        ),
      );

      await lifecycle.load(manifest.id, '/tmp/code');

      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.warn);
      expect(
        entry.message,
        'Lyrics plugin incompatible (${manifest.id} ${manifest.version})',
      );
    });

    test('logs a failed load with its context', () async {
      when(
        () => engine.loadFromDisk(
          codeDir: any(named: 'codeDir'),
          dataDir: any(named: 'dataDir'),
        ),
      ).thenThrow(Exception('offline'));

      await lifecycle.load(manifest.id, '/tmp/code');

      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.error);
      expect(entry.message, 'Lyrics plugin load failed (${manifest.id})');
      expect(entry.stack, isNotNull);
    });
  });
}
