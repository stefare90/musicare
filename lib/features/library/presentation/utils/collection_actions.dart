import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:musicare_host_sdk/metadata.dart';
import 'package:music_are/core/di/injection.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/features/player/data/models/pending_source.dart';
import 'package:music_are/features/player/presentation/cubit/player_cubit.dart';
import 'package:music_are/core/errors/exception_localizer.dart';

abstract class CollectionActions {
  static void playAll(
    BuildContext context, {
    required List<Track> tracks,
    PendingSource? pending,
  }) {
    if (tracks.isEmpty) return;
    unawaited(
      context.read<PlayerCubit>().playQueue(tracks, index: 0, pending: pending),
    );
  }

  static void playShuffled(
    BuildContext context, {
    required List<Track> tracks,
    PendingSource? pending,
  }) {
    if (tracks.isEmpty) return;
    final player = context.read<PlayerCubit>();
    final startIndex = tracks.length == 1 ? 0 : Random().nextInt(tracks.length);
    unawaited(player.playQueue(tracks, index: startIndex, pending: pending));
    player.toggleShuffle();
  }

  static Future<void> playAllNext(
    BuildContext context, {
    required Future<List<Track>?> Function() loadAll,
    required int total,
  }) => _enqueue(context, loadAll: loadAll, total: total, next: true);

  static Future<void> addAllToQueue(
    BuildContext context, {
    required Future<List<Track>?> Function() loadAll,
    required int total,
  }) => _enqueue(context, loadAll: loadAll, total: total, next: false);

  static Future<void> _enqueue(
    BuildContext context, {
    required Future<List<Track>?> Function() loadAll,
    required int total,
    required bool next,
  }) async {
    sl<NoticeBus>().emit(Notice.message(context.l10n.addingTracks(total)));
    late final List<Track>? tracks;
    try {
      tracks = await loadAll();
    } catch (error, stack) {
      AppLog.instance.error(
        AppLogArea.metadata,
        'Queue all failed',
        error: error,
        stack: stack,
      );
      if (!context.mounted) return;
      sl<NoticeBus>().emit(
        error.needsNotice
            ? Notice.error(error)
            : Notice.message(context.l10n.failedToQueueTracks),
      );
      return;
    }
    if (tracks == null || !context.mounted) return;
    final player = context.read<PlayerCubit>();
    if (next) {
      player.insertAllNext(tracks);
      sl<NoticeBus>().emit(
        Notice.message(context.l10n.addedTracksToPlayNext(tracks.length)),
      );
    } else {
      player.addAllToQueue(tracks);
      sl<NoticeBus>().emit(
        Notice.message(context.l10n.addedTracksToQueue(tracks.length)),
      );
    }
  }
}
