import 'dart:async';

import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/features/plugin/lyrics/data/services/lyrics_plugin_engine.dart';
import 'package:music_are/features/plugin/shared/data/capabilities/plugin_lifecycle.dart';
import 'package:music_are/features/plugin/shared/data/exceptions/plugin_exceptions.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_manifest.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:music_are/features/plugin/shared/data/services/plugin_storage.dart';
import 'package:musicare_host_sdk/lyrics.dart' show lyricsContractVersion;

class LyricsPluginLifecycle implements PluginLifecycle {
  LyricsPluginLifecycle(this._engine, this._storage);

  final LyricsPluginEngine _engine;
  final PluginStorage _storage;
  final StreamController<PluginLifecycleState> _changes =
      StreamController<PluginLifecycleState>.broadcast();
  PluginLifecycleState _state = const PluginLifecycleState.notConfigured();

  @override
  PluginType get type => PluginType.lyrics;

  @override
  PluginLifecycleState get state => _state;

  @override
  Stream<PluginLifecycleState> get changes => _changes.stream;

  @override
  String get hostSdkVersion => lyricsContractVersion;

  @override
  bool isCompatible(PluginManifest manifest) => _engine.isCompatible(manifest);

  @override
  void validate(PluginManifest manifest) => _engine.checkManifest(manifest);

  @override
  Future<Object?> load(String pluginId, String codeDir) async {
    _emit(const PluginLifecycleState.loading());
    try {
      await _engine.loadFromDisk(
        codeDir: codeDir,
        dataDir: (await _storage.dataDir(PluginType.lyrics, pluginId)).path,
      );
      final manifest = _engine.activeManifest!;
      _emit(PluginLifecycleState.loaded(manifest, port: _engine.activePort));
      AppLog.instance.info(
        AppLogArea.plugin,
        'Lyrics plugin loaded (${manifest.id} ${manifest.version} on port ${_engine.activePort})',
      );
      return null;
    } on IncompatibleSdkVersionException catch (error) {
      AppLog.instance.warn(
        AppLogArea.plugin,
        'Lyrics plugin incompatible (${error.manifest.id} ${error.manifest.version})',
        error: error,
      );
      _emit(PluginLifecycleState.incompatible(error.manifest));
      return error;
    } catch (error, stack) {
      AppLog.instance.error(
        AppLogArea.plugin,
        'Lyrics plugin load failed ($pluginId)',
        error: error,
        stack: stack,
      );
      _emit(PluginLifecycleState.failure(error));
      return error;
    }
  }

  @override
  Future<void> unload() async {
    await _engine.terminate();
    _emit(const PluginLifecycleState.notConfigured());
  }

  void _emit(PluginLifecycleState state) {
    _state = state;
    if (!_changes.isClosed) _changes.add(state);
  }
}
