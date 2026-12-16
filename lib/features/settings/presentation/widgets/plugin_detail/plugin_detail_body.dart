import 'package:flutter/material.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_manifest.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:music_are/features/settings/presentation/widgets/plugin_detail/plugin_detail_header.dart';
import 'package:music_are/features/settings/presentation/widgets/plugin_detail/plugin_version_section.dart';

class PluginDetailBody extends StatelessWidget {
  final PluginType type;
  final PluginManifest manifest;
  final List<Widget> sections;

  const PluginDetailBody({
    super.key,
    required this.type,
    required this.manifest,
    this.sections = const [],
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24.0),
      children: [
        PluginDetailHeader(type: type, manifest: manifest),
        PluginVersionSection(manifest: manifest),
        ...sections,
      ],
    );
  }
}
