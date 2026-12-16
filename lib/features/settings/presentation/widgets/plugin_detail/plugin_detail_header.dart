import 'package:flutter/material.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/core/theme/theme_extension.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_manifest.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:music_are/features/plugin/shared/presentation/utils/plugin_type_icon.dart';
import 'package:music_are/features/plugin/shared/presentation/utils/plugin_type_localizer.dart';
import 'package:music_are/features/settings/presentation/widgets/plugin_detail/plugin_repository_link.dart';

class PluginDetailHeader extends StatelessWidget {
  final PluginType type;
  final PluginManifest? manifest;

  const PluginDetailHeader({
    super.key,
    required this.type,
    this.manifest,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = manifest;
    final repository = current?.repository;

    final title = current?.name ?? l10n.settingsNotConfigured;
    final subtitle = current == null
        ? type.toLocalizedString(context)
        : '${l10n.byAuthor(current.author)} · '
              '${type.toLocalizedString(context)}';
    final description = current?.description ?? type.purpose(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(type.icon, size: 40.0),
          const SizedBox(width: 16.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.textTheme.titleLarge),
                const SizedBox(height: 2.0),
                Text(
                  subtitle,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 12.0),
                  Text(description, style: context.textTheme.bodyMedium),
                ],
                if (repository != null && repository.isNotEmpty)
                  PluginRepositoryLink(repository: repository),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
