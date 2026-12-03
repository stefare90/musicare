import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/services/preferences_service.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:music_are/features/plugin/shared/data/services/plugin_storage.dart';
import 'package:musicare_runtime_host/musicare_runtime_host.dart';

class RuntimePorts {
  RuntimePorts(Map<Subsystem, int> ports) : _ports = Map.unmodifiable(ports);

  final Map<Subsystem, int> _ports;

  int portOf(Subsystem subsystem) {
    final port = _ports[subsystem];
    if (port == null) {
      throw RuntimeNotStartedException('${subsystem.name} is not running.');
    }
    return port;
  }
}

class PluginRuntimeBoot {
  PluginRuntimeBoot({
    required this.host,
    required this.preferences,
    required this.storage,
    Future<bool> Function(int port)? ping,
    int? Function()? processId,
  }) : _ping = ping ?? _pingOverHttp,
       _processId = processId ?? (() => pid);

  final RuntimeHost host;
  final PreferencesService preferences;
  final PluginStorage storage;

  final Future<bool> Function(int port) _ping;
  final int? Function() _processId;

  static const String _pidField = 'pid';
  static const String _portsField = 'ports';
  static const Duration _probeTimeout = Duration(seconds: 2);

  Future<RuntimePorts> start() async {
    final saved = _readSession();
    if (saved != null && await _isServing(saved)) {
      AppLog.instance.info(
        AppLogArea.runtime,
        'Runtime session reused (pid ${saved.pid}, ${_portsLabel(saved.ports)})',
      );
      return RuntimePorts(saved.ports);
    }

    await _prepareStore();
    await host.start();
    final ports = <Subsystem, int>{
      for (final subsystem in host.subsystems)
        subsystem: host.portOf(subsystem),
    };
    final processId = _processId();
    await preferences.setRuntimeSession(
      jsonEncode({
        _pidField: processId,
        _portsField: {
          for (final entry in ports.entries) entry.key.name: entry.value,
        },
      }),
    );
    AppLog.instance.info(
      AppLogArea.runtime,
      'Runtime started (pid $processId, ${_portsLabel(ports)})',
    );
    return RuntimePorts(ports);
  }

  // Runs only on a real boot: a reattached interpreter may still read the retired dirs.
  Future<void> _prepareStore() async {
    final keep = <String>{};
    for (final type in PluginType.values) {
      final id = preferences.activePluginId(type);
      final versionDir = preferences.activePluginVersionDir(type);
      if (id == null ||
          id.isEmpty ||
          versionDir == null ||
          versionDir.isEmpty) {
        continue;
      }
      if (await storage.installed(type, id, versionDir) == null) continue;
      keep.add(storage.versionDirKey(type, id, versionDir));
    }
    await storage.prune(keep: keep);
  }

  Future<bool> _isServing(_RuntimeSession session) async {
    final current = _processId();
    if (current == null || current != session.pid) return false;
    final answers = await Future.wait(session.ports.values.map(_ping));
    return answers.every((serving) => serving);
  }

  _RuntimeSession? _readSession() {
    final raw = preferences.getRuntimeSession();
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final pid = decoded[_pidField];
      final stored = decoded[_portsField];
      if (pid is! int || stored is! Map<String, dynamic>) return null;

      final ports = <Subsystem, int>{};
      for (final subsystem in host.subsystems) {
        final port = stored[subsystem.name];
        if (port is int) ports[subsystem] = port;
      }
      if (ports.length != host.subsystems.length) return null;
      return _RuntimeSession(pid: pid, ports: ports);
    } on FormatException catch (error) {
      AppLog.instance.warn(
        AppLogArea.runtime,
        'Ignoring an unreadable runtime session',
        error: error,
      );
      return null;
    }
  }

  static String _portsLabel(Map<Subsystem, int> ports) =>
      ports.entries.map((entry) => '${entry.key.name}:${entry.value}').join(', ');

  static Future<bool> _pingOverHttp(int port) async {
    try {
      final response = await http
          .get(Uri.parse('http://127.0.0.1:$port/ping'))
          .timeout(_probeTimeout);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

class _RuntimeSession {
  const _RuntimeSession({required this.pid, required this.ports});

  final int pid;
  final Map<Subsystem, int> ports;
}
