import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_are/core/di/injection.dart';
import 'package:music_are/core/services/screen_awake.dart';
import 'package:music_are/core/services/preferences_service.dart';
import 'package:music_are/features/lyrics/data/repositories/lyrics_repository.dart';
import 'package:music_are/features/lyrics/presentation/cubit/lyrics_cubit.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/features/lyrics/presentation/cubit/lyrics_state.dart';
import 'package:music_are/features/lyrics/presentation/widgets/lyrics_track_pill.dart';
import 'package:music_are/features/lyrics/presentation/widgets/lyrics_translation_button.dart';
import 'package:music_are/features/lyrics/presentation/widgets/lyrics_view.dart';
import 'package:music_are/features/player/presentation/cubit/player_cubit.dart';
import 'package:music_are/features/player/presentation/cubit/player_state.dart';

class LyricsPage extends StatefulWidget {
  const LyricsPage({super.key});

  @override
  State<LyricsPage> createState() => _LyricsPageState();
}

class _LyricsPageState extends State<LyricsPage> {
  @override
  void initState() {
    super.initState();
    unawaited(sl<ScreenAwake>().enable());
  }

  @override
  void dispose() {
    unawaited(sl<ScreenAwake>().disable());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final track = context.read<PlayerCubit>().state.currentTrack;
    if (track == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).maybePop();
      });
      return const Scaffold();
    }

    final appLanguage = Localizations.localeOf(context).languageCode;

    return BlocProvider<LyricsCubit>(
      create: (_) => LyricsCubit(
        sl<LyricsRepository>(),
        sl<PreferencesService>(),
        appLanguage: appLanguage,
      ),
      child: Scaffold(
        appBar: AppBar(title: Text(context.l10n.lyricsTitle)),
        body: Stack(
          children: [
            Positioned.fill(
              child: SafeArea(
                top: false,
                child: LyricsView(track: track),
              ),
            ),
            Positioned(
              top: 4.0,
              left: 16.0,
              right: 16.0,
              child: BlocBuilder<PlayerCubit, PlayerState>(
                buildWhen: (previous, next) =>
                    previous.currentTrack?.id != next.currentTrack?.id,
                builder: (context, state) {
                  final current = state.currentTrack;
                  if (current == null) return const SizedBox.shrink();
                  return Center(child: LyricsTrackPill(track: current));
                },
              ),
            ),
          ],
        ),
        floatingActionButton: BlocBuilder<LyricsCubit, LyricsState>(
          builder: (context, state) {
            if (state.status != LyricsStatus.data || !state.canTranslate) {
              return const SizedBox.shrink();
            }
            return SafeArea(
              top: false,
              child: LyricsTranslationButton(state: state),
            );
          },
        ),
      ),
    );
  }
}
