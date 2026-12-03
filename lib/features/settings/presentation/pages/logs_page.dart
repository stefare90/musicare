import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/theme/theme_extension.dart';
import 'package:music_are/core/widgets/dialogs.dart';
import 'package:music_are/core/log/log_report.dart';
import 'package:music_are/features/settings/presentation/widgets/logs/log_entry_tile.dart';
import 'package:package_info_plus/package_info_plus.dart';

class LogsPage extends StatefulWidget {
  const LogsPage({super.key});

  @override
  State<LogsPage> createState() => _LogsPageState();
}

class _LogsPageState extends State<LogsPage> {
  late final Future<PackageInfo?> _packageInfo = _loadPackageInfo();
  late List<AppLogEntry> _entries;

  @override
  void initState() {
    super.initState();
    _entries = AppLog.instance.snapshot();
  }

  Future<PackageInfo?> _loadPackageInfo() async {
    try {
      return await PackageInfo.fromPlatform();
    } catch (error) {
      AppLog.instance.warn(AppLogArea.ui, 'Package info unavailable', error: error);
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.logsTitle),
        actions: [
          IconButton(
            tooltip: l10n.logsRefresh,
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: l10n.logsCopy,
            onPressed: _entries.isEmpty ? null : _copyAll,
            icon: const Icon(Icons.copy_rounded),
          ),
          IconButton(
            tooltip: l10n.logsClear,
            onPressed: _entries.isEmpty ? null : _clearLog,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: _entries.isEmpty
          ? Center(
              child: Text(
                l10n.logsEmpty,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              itemCount: _entries.length,
              itemBuilder: (context, index) =>
                  LogEntryTile(entry: _entries[index]),
              separatorBuilder: (context, index) =>
                  const Divider(height: 1.0, indent: 16.0, endIndent: 16.0),
            ),
    );
  }

  void _refresh() {
    setState(() => _entries = AppLog.instance.snapshot());
  }

  Future<void> _copyAll() async {
    final l10n = context.l10n;
    final info = await _packageInfo;
    final text = buildLogReport(
      appVersion: info?.version ?? l10n.logsUnknown,
      buildNumber: info?.buildNumber ?? l10n.logsUnknown,
      operatingSystem: Platform.operatingSystem,
      operatingSystemVersion: Platform.operatingSystemVersion,
      at: DateTime.now(),
      entries: _entries,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    Dialogs.showSnackBar(context, message: l10n.logsCopied);
  }

  Future<void> _clearLog() async {
    final l10n = context.l10n;
    final confirmed = await Dialogs.confirm(
      context,
      title: l10n.logsClearTitle,
      message: l10n.logsClearMessage,
      confirmLabel: l10n.logsClear,
    );
    if (!confirmed || !mounted) return;
    AppLog.instance.clear();
    setState(() => _entries = AppLog.instance.snapshot());
  }
}
