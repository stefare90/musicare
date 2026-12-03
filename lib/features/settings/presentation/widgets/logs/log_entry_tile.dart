import 'package:flutter/material.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/theme/theme_extension.dart';
import 'package:music_are/core/log/log_report.dart';

class LogEntryTile extends StatelessWidget {
  const LogEntryTile({super.key, required this.entry});

  final AppLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final errorLine = logErrorLine(entry);
    final stackLine = logStackLine(entry);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${formatLogClock(entry.at)}  '
            '${entry.level.name.toUpperCase()}  ${entry.area.name}',
            style: context.textTheme.labelSmall?.copyWith(
              color: _levelColor(context),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2.0),
          Text(
            truncateLogLine(entry.message),
            style: context.textTheme.bodyMedium,
          ),
          if (errorLine != null)
            Text(
              truncateLogLine(errorLine),
              style: context.textTheme.bodySmall?.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
          if (stackLine != null && stackLine != errorLine)
            Text(
              truncateLogLine(stackLine),
              style: context.textTheme.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }

  Color _levelColor(BuildContext context) => switch (entry.level) {
    AppLogLevel.error => context.colorScheme.error,
    AppLogLevel.warn => context.semanticColors.warning,
    _ => context.colorScheme.onSurfaceVariant,
  };
}
