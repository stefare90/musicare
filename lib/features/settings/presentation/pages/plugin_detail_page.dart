import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_are/features/plugin/management/presentation/cubit/plugin_manager_cubit.dart';
import 'package:music_are/features/plugin/management/presentation/cubit/plugin_manager_state.dart';
import 'package:music_are/features/plugin/shared/presentation/cubit/plugin_session_cubit.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:music_are/features/plugin/shared/presentation/utils/plugin_type_localizer.dart';
import 'package:music_are/features/settings/presentation/widgets/plugin_detail/plugin_account_section.dart';
import 'package:music_are/features/settings/presentation/widgets/plugin_detail/plugin_actions_section.dart';
import 'package:music_are/features/settings/presentation/widgets/plugin_detail/plugin_detail_body.dart';
import 'package:music_are/features/settings/presentation/widgets/plugin_detail/plugin_detail_header.dart';

class PluginDetailPage extends StatelessWidget {
  final PluginType type;

  const PluginDetailPage({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(type.toLocalizedString(context))),
      body: BlocBuilder<PluginManagerCubit, PluginManagerState>(
        builder: (context, state) {
          final manifest =
              state.slot(type).installed ??
              context.watch<PluginSessionCubit>().manifestOf(type);
          if (manifest == null) {
            return _NotConfiguredBody(type: type);
          }

          return PluginDetailBody(
            type: type,
            manifest: manifest,
            sections: [
              PluginAccountSection(type: type),
              PluginActionsSection(type: type),
            ],
          );
        },
      ),
    );
  }
}

class _NotConfiguredBody extends StatelessWidget {
  final PluginType type;

  const _NotConfiguredBody({required this.type});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24.0),
      children: [
        PluginDetailHeader(type: type),
        PluginActionsSection(type: type),
      ],
    );
  }
}
