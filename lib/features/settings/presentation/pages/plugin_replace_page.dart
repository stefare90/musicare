import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/core/router/app_navigator.dart';
import 'package:music_are/core/theme/theme_extension.dart';
import 'package:music_are/features/plugin/discovery/presentation/widgets/plugin_discovery_widget.dart';
import 'package:music_are/features/plugin/management/presentation/cubit/plugin_manager_cubit.dart';
import 'package:music_are/features/plugin/management/presentation/cubit/plugin_manager_state.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_manifest.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:music_are/features/plugin/shared/presentation/cubit/plugin_session_cubit.dart';
import 'package:music_are/features/plugin/shared/presentation/utils/plugin_type_localizer.dart';

class PluginReplacePage extends StatelessWidget {
  final PluginType type;

  const PluginReplacePage({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final localizedType = type.toLocalizedString(context);
    final managerSlot = context.select<PluginManagerCubit, PluginSlotState>(
      (cubit) => cubit.state.slot(type),
    );
    final installed =
        managerSlot.installed ??
        context.select<PluginSessionCubit, PluginManifest?>(
          (cubit) => cubit.manifestOf(type),
        );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.pluginReplacePageTitle),
            Text(
              localizedType,
              style: context.textTheme.labelSmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: PluginDiscoveryWidget(
            pluginType: type,
            installed: installed,
            header: context.l10n.pluginSetupDiscoveryHeader(localizedType),
            onSelected: (manifest) => _replace(context, manifest),
          ),
        ),
      ),
    );
  }

  Future<void> _replace(BuildContext context, PluginManifest manifest) async {
    final cubit = context.read<PluginManagerCubit>();
    await cubit.change(type, manifest);
    if (!context.mounted) return;
    if (cubit.state.slot(type).error == null) AppNavigator.pop(context);
  }
}
