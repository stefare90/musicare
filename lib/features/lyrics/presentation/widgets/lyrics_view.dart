import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_are/core/di/injection.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/core/theme/theme_extension.dart';
import 'package:music_are/core/widgets/error_card.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_lyrics.dart';
import 'package:music_are/features/lyrics/presentation/widgets/plain_lyrics_list.dart';
import 'package:music_are/features/lyrics/presentation/widgets/synced_lyrics_list.dart';
import 'package:music_are/features/lyrics/presentation/cubit/lyrics_cubit.dart';
import 'package:music_are/features/lyrics/presentation/cubit/lyrics_state.dart';
import 'package:music_are/features/lyrics/presentation/errors/lyrics_error_table.dart';
import 'package:music_are/features/player/presentation/cubit/player_cubit.dart';
import 'package:music_are/features/player/presentation/cubit/player_state.dart';
import 'package:musicare_host_sdk/metadata.dart' show Track;

class LyricsView extends StatefulWidget {
  final Track track;

  const LyricsView({super.key, required this.track});

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  late final ScrollController _scrollController;
  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    unawaited(context.read<LyricsCubit>().load(widget.track));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PlayerCubit, PlayerState>(
      listenWhen: (previous, next) =>
          previous.currentTrack?.id != next.currentTrack?.id,
      listener: (context, state) {
        final track = state.currentTrack;
        if (track == null) {
          Navigator.of(context).pop();
          return;
        }
        unawaited(context.read<LyricsCubit>().load(track));
      },
      child: BlocConsumer<LyricsCubit, LyricsState>(
        listenWhen: (previous, next) =>
            next.translationError != null &&
            !identical(previous.translationError, next.translationError),
        listener: (context, state) {
          final error = state.translationError;
          if (error == null) return;
          final cubit = context.read<LyricsCubit>();
          sl<NoticeBus>().emit(
            Notice.error(
              LyricsTranslationFailure(
                error,
                onRetry: () {
                  if (!cubit.isClosed) {
                    unawaited(cubit.retryTranslation());
                  }
                },
              ),
            ),
          );
        },
        builder: (context, state) {
          return _content(context, state, _scrollController);
        },
      ),
    );
  }

  Widget _content(
    BuildContext context,
    LyricsState state,
    ScrollController scrollController,
  ) {
    final l10n = context.l10n;
    switch (state.status) {
      case LyricsStatus.loading:
        return const SkeletonLyrics();
      case LyricsStatus.noPlugin:
        return _message(
          context,
          scrollController,
          Icons.extension_off_outlined,
          l10n.lyricsNoPlugin,
        );
      case LyricsStatus.unsupported:
        return _message(
          context,
          scrollController,
          Icons.info_outline_rounded,
          l10n.lyricsUnsupported,
        );
      case LyricsStatus.instrumental:
        return _message(
          context,
          scrollController,
          Icons.music_note_outlined,
          l10n.lyricsInstrumental,
        );
      case LyricsStatus.empty:
        return _message(
          context,
          scrollController,
          Icons.lyrics_outlined,
          l10n.lyricsEmpty,
        );
      case LyricsStatus.error:
        return Center(
          child: SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(24.0),
            child: ErrorCard(
              error: state.error!,
              onRetry: () => context.read<LyricsCubit>().retry(),
            ),
          ),
        );
      case LyricsStatus.data:
        return _data(context, state, scrollController);
    }
  }

  Widget _message(
    BuildContext context,
    ScrollController scrollController,
    IconData icon,
    String message,
  ) {
    return Center(
      child: SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(32.0, 24.0, 32.0, 24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: context.colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }

  Widget _data(
    BuildContext context,
    LyricsState state,
    ScrollController scrollController,
  ) {
    final original = state.lyrics!;
    final translation = state.translationEnabled ? state.translation : null;
    final canSeek =
        state.trackId == context.read<PlayerCubit>().state.currentTrack?.id;

    if (original.syncedLines.isNotEmpty) {
      return SyncedLyricsList(
        original: original,
        translation: translation,
        canSeek: canSeek,
        scrollController: scrollController,
      );
    }
    return PlainLyricsList(
      original: original,
      translation: translation,
      scrollController: scrollController,
    );
  }
}
