import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_are/features/plugin/lyrics/data/services/lyrics_plugin_engine.dart';
import 'package:music_are/features/plugin/shared/data/exceptions/plugin_exceptions.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_manifest.dart';
import 'package:musicare_host_sdk/lyrics.dart';

class FakeLyricsClient extends Fake implements LyricsClient {
  @override
  final Uri baseUri = Uri.parse('http://127.0.0.1:9767');

  String? loadedCodeDir;
  String? loadedDataDir;

  @override
  Future<Map<String, dynamic>> loadPlugin({
    required String codeDir,
    required String dataDir,
    String moduleName = 'main',
  }) async {
    loadedCodeDir = codeDir;
    loadedDataDir = dataDir;
    return {'loaded': 'LRCLIB Lyrics', 'id': 'test', 'version': '1.0.0'};
  }

  @override
  Future<dynamic> call(String method, [Map<String, dynamic>? args]) async {
    switch (method) {
      case 'lyrics.get_lyrics':
        return {
          'synced_lines': [
            {'time_ms': 1000, 'text': 'Hello'},
            {'time_ms': 4000, 'text': ''},
          ],
          'plain_text': 'Hello',
          'instrumental': false,
        };
      case 'lyrics.translate':
        return {
          'synced_lines': [
            {'time_ms': 1000, 'text': 'Ciao'},
            {'time_ms': 4000, 'text': ''},
          ],
          'plain_text': 'Ciao',
          'instrumental': false,
        };
      case 'lyrics.languages':
        return ['it', 'en'];
      default:
        throw UnimplementedError(method);
    }
  }
}

String createPluginDir(
  Directory root, {
  String type = 'lyrics',
  String sdkVersion = lyricsContractVersion,
  String version = '1.0.0',
}) {
  final dir = Directory('${root.path}/plugin')..createSync(recursive: true);
  File('${dir.path}/plugin.json').writeAsStringSync(
    jsonEncode({
      'id': 'org.musicare.lyrics.test',
      'packageId': 'musicare_lyrics_test_plugin',
      'type': type,
      'name': 'LRCLIB Lyrics',
      'version': version,
      'pluginSdkVersion': sdkVersion,
      'author': 'MusicAre Team',
      'description': 'Test lyrics plugin',
    }),
  );
  return dir.path;
}

void main() {
  group('LyricsPluginEngine Unit Tests', () {
    late FakeLyricsClient client;
    late LyricsPluginEngine engine;
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('lyrics_engine_test_');
      client = FakeLyricsClient();
      engine = LyricsPluginEngine(client: client);
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test('loadFromDisk loads the plugin from the directory', () async {
      final dir = createPluginDir(tempDir);

      await engine.loadFromDisk(codeDir: dir, dataDir: '${tempDir.path}/data');

      expect(engine.hasLyrics, isTrue);
      expect(engine.activePluginId, 'org.musicare.lyrics.test');
      expect(engine.activePort, 9767);
      expect(engine.activeManifest?.name, 'LRCLIB Lyrics');
      expect(client.loadedCodeDir, dir);
      expect(client.loadedDataDir, '${tempDir.path}/data');
    });

    test('loadFromDisk throws when plugin.json is missing', () {
      expect(
        () => engine.loadFromDisk(
          codeDir: '${tempDir.path}/missing',
          dataDir: '${tempDir.path}/data',
        ),
        throwsA(isA<PluginFileNotFoundException>()),
      );
    });

    test('loadFromDisk rejects a non-lyrics manifest', () {
      final dir = createPluginDir(tempDir, type: 'metadata');

      expect(
        () => engine.loadFromDisk(
          codeDir: dir,
          dataDir: '${tempDir.path}/data',
        ),
        throwsA(isA<InvalidPluginTypeException>()),
      );
    });

    test('loadFromDisk throws on an SDK mismatch', () {
      final dir = createPluginDir(tempDir, sdkVersion: '9.0.0');

      expect(
        () => engine.loadFromDisk(
          codeDir: dir,
          dataDir: '${tempDir.path}/data',
        ),
        throwsA(isA<IncompatibleSdkVersionException>()),
      );
    });

    test('isCompatible reflects the manifest checks', () {
      final dir = createPluginDir(tempDir);
      final manifest = PluginManifest.fromJson(
        jsonDecode(File('$dir/plugin.json').readAsStringSync())
            as Map<String, dynamic>,
      );

      expect(engine.isCompatible(manifest), isTrue);
    });

    test('lyrics throws when no plugin is loaded', () {
      expect(() => engine.lyrics, throwsA(isA<PluginNotLoadedException>()));
    });

    test('getLyrics delegates to the loaded plugin', () async {
      await engine.loadFromDisk(
        codeDir: createPluginDir(tempDir),
        dataDir: '${tempDir.path}/data',
      );

      final lyrics = await engine.getLyrics(
        const LyricsQuery(trackName: 'Test', artistName: 'Artist'),
      );

      expect(lyrics.syncedLines, hasLength(2));
      expect(lyrics.syncedLines.first.text, 'Hello');
      expect(lyrics.syncedLines[1].text, isEmpty);
    });

    test('translate keeps the timestamps', () async {
      await engine.loadFromDisk(
        codeDir: createPluginDir(tempDir),
        dataDir: '${tempDir.path}/data',
      );
      final original = await engine.getLyrics(
        const LyricsQuery(trackName: 'Test', artistName: 'Artist'),
      );

      final translated = await engine.translate(original, 'it');

      expect(translated.timestamps, original.timestamps);
      expect(translated.syncedLines.first.text, 'Ciao');
    });

    test('languages returns the provider targets', () async {
      await engine.loadFromDisk(
        codeDir: createPluginDir(tempDir),
        dataDir: '${tempDir.path}/data',
      );

      expect(await engine.languages(), ['it', 'en']);
    });

    test('terminate clears the active plugin state', () async {
      await engine.loadFromDisk(
        codeDir: createPluginDir(tempDir),
        dataDir: '${tempDir.path}/data',
      );
      expect(engine.hasLyrics, isTrue);

      await engine.terminate();

      expect(engine.hasLyrics, isFalse);
      expect(engine.activeManifest, isNull);
      expect(engine.activePluginDir, isNull);
    });
  });
}
