import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:musicare_host_sdk/metadata.dart';
import 'package:music_are/core/di/injection.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/core/router/app_navigator.dart';
import 'package:music_are/core/widgets/bottom_sheets/audio_source_bottom_sheet.dart';
import 'package:music_are/core/widgets/bottom_sheets/queue_bottom_sheet.dart';
import 'package:music_are/features/plugin/shared/presentation/cubit/plugin_session_cubit.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';

class PlayerSecondaryActions extends StatelessWidget {
  final Track track;

  const PlayerSecondaryActions({super.key, required this.track});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          icon: const Icon(Icons.graphic_eq_rounded),
          tooltip: context.l10n.audioStreamCandidates,
          onPressed: () => AudioSourceBottomSheet.show(context, track),
        ),
        IconButton(
          icon: const Icon(Icons.lyrics_outlined),
          tooltip: context.l10n.lyricsTitle,
          onPressed: () => _openLyrics(context),
        ),
        IconButton(
          icon: const Icon(Icons.queue_music_rounded),
          tooltip: context.l10n.playbackQueue,
          onPressed: () => QueueBottomSheet.show(context),
        ),
      ],
    );
  }

  void _openLyrics(BuildContext context) {
    if (context.read<PluginSessionCubit>().isLoaded(PluginType.lyrics)) {
      AppNavigator.toLyrics(context);
      return;
    }

    sl<NoticeBus>().emit(
      Notice.message(
        context.l10n.lyricsNoPlugin,
        action: (
          label: context.l10n.pluginActionInstall,
          onAction: () {
            if (context.mounted) {
              AppNavigator.toPluginPicker(context, PluginType.lyrics);
            }
          },
        ),
      ),
    );
  }
}
