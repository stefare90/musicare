import 'package:musicare_host_sdk/metadata.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/features/listening/data/services/listen_sink.dart';
import 'package:music_are/features/plugin/metadata/data/services/metadata_plugin_engine.dart';
import 'package:music_are/features/plugin/metadata/presentation/cubit/user_cubit.dart';

class MetadataHistorySink implements ListenSink {
  MetadataHistorySink(this._engine, this._user, {AppLog? log})
    : _log = log ?? AppLog.instance;

  final MetadataPluginEngine _engine;
  final UserSession _user;
  final AppLog _log;
  String? _unsupportedPluginId;

  @override
  Future<void> submit(ListenEvent event) async {
    if (!_user.isAuthenticated) return;

    final pluginId = _engine.metadataManifest?.id;
    if (pluginId == null || pluginId == _unsupportedPluginId) return;

    try {
      await _engine.metadata.listen.record(event);
    } on MetadataUnsupportedException catch (error) {
      _unsupportedPluginId = pluginId;
      _log.warn(
        AppLogArea.metadata,
        'Listening history is not supported by $pluginId',
        error: error,
      );
    } catch (error) {
      _log.error(
        AppLogArea.metadata,
        'Listening history delivery failed',
        error: error,
      );
    }
  }
}
