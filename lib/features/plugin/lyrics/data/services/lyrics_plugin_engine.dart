import 'dart:convert';
import 'dart:io';

import 'package:music_are/features/plugin/shared/data/exceptions/plugin_exceptions.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_manifest.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:musicare_host_sdk/lyrics.dart'
    show
        ILyrics,
        Lyrics,
        LyricsAdapter,
        LyricsClient,
        LyricsQuery,
        lyricsContractVersion;
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';

class LyricsPluginEngine {
  LyricsPluginEngine({required this._client});

  final LyricsClient _client;
  ILyrics? _lyrics;
  PluginManifest? _activeManifest;
  String? _activePluginDir;

  ILyrics get lyrics {
    final plugin = _lyrics;
    if (plugin == null) {
      throw PluginNotLoadedException();
    }
    return plugin;
  }

  bool get hasLyrics => _lyrics != null;
  int get activePort => _client.baseUri.port;
  PluginManifest? get activeManifest => _activeManifest;
  String? get activePluginId => _activeManifest?.id;
  String? get activePluginDir => _activePluginDir;

  bool isCompatible(PluginManifest manifest) {
    try {
      checkManifest(manifest);
      return true;
    } on PluginException {
      return false;
    }
  }

  Future<void> loadFromDisk({
    required String codeDir,
    required String dataDir,
  }) async {
    final jsonFile = File(p.join(codeDir, 'plugin.json'));
    if (!jsonFile.existsSync()) {
      throw PluginFileNotFoundException(codeDir);
    }

    final manifest = PluginManifest.fromJson(
      jsonDecode(jsonFile.readAsStringSync()) as Map<String, dynamic>,
    );
    checkManifest(manifest);
    await _client.loadPlugin(codeDir: codeDir, dataDir: dataDir);
    _lyrics = LyricsAdapter(_client);
    _activePluginDir = codeDir;
    _activeManifest = manifest;
  }

  Future<Lyrics> getLyrics(LyricsQuery query) => lyrics.getLyrics(query);

  Future<Lyrics> translate(Lyrics source, String targetLanguage) =>
      lyrics.translate(source, targetLanguage);

  Future<List<String>> languages() => lyrics.languages();

  Future<void> terminate() async {
    _lyrics = null;
    _activeManifest = null;
    _activePluginDir = null;
  }

  void checkManifest(PluginManifest manifest) {
    if (manifest.pluginType != PluginType.lyrics) {
      throw InvalidPluginTypeException(
        expectedType: PluginType.lyrics.name,
        actualType: manifest.type,
      );
    }

    final hostVersion = Version.parse(lyricsContractVersion);
    final pluginVersion = Version.parse(manifest.pluginSdkVersion);
    if (!VersionConstraint.compatibleWith(pluginVersion).allows(hostVersion)) {
      throw IncompatibleSdkVersionException(
        manifest: manifest,
        hostVersion: lyricsContractVersion,
      );
    }
  }
}
