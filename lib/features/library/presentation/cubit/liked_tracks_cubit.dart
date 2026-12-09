import 'dart:async';

import 'package:musicare_host_sdk/metadata.dart';
import 'package:music_are/core/cubit/safe_cubit.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/models/section_state.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/features/library/presentation/cubit/liked_tracks_state.dart';
import 'package:music_are/features/player/data/models/pending_source.dart';
import 'package:music_are/features/plugin/metadata/data/repositories/library_repository.dart';
import 'package:music_are/features/plugin/metadata/presentation/cubit/user_cubit.dart';
import 'package:music_are/features/plugin/shared/data/exceptions/plugin_exceptions.dart';
import 'package:music_are/core/errors/exception_localizer.dart';

class LikedTracksCubit extends SafeCubit<LikedTracksState> {
  final LibraryRepository _library;
  final NoticeBus _notices;
  final UserSavedMediaIndex _savedMedia;
  final UserFavorites _favorites;
  StreamSubscription<MediaItemType>? _savedMediaSubscription;
  bool _isLoading = false;

  /// A saved-track change arrived while a load was in flight: that fetch returns
  /// pre-change data, so one more load runs after it.
  bool _pendingReload = false;
  bool _skipNextTrackEvent = false;

  static const int _pageSize = 20;

  LikedTracksCubit(
    this._library,
    this._notices, {
    required this._savedMedia,
    required this._favorites,
  }) : super(const LikedTracksState()) {
    _savedMediaSubscription = _savedMedia.savedChanges
        .where((type) => type == MediaItemType.track)
        .listen((_) {
          if (_skipNextTrackEvent) {
            _skipNextTrackEvent = false;
            return;
          }
          unawaited(load(queueIfBusy: true));
        });
  }

  Future<void> load({bool queueIfBusy = false}) async {
    if (_isLoading) {
      if (queueIfBusy) _pendingReload = true;
      return;
    }
    if (!_library.hasMetadata) {
      emit(
        LikedTracksState(
          tracks: SectionState.error(
            PluginNotLoadedException(),
            state.tracks.data,
          ),
        ),
      );
      return;
    }

    _isLoading = true;
    emit(state.copyWith(tracks: SectionState.loading(state.tracks.data)));
    try {
      final result = await _library.savedTracks(offset: 0, limit: _pageSize);
      emit(state.copyWith(tracks: SectionState.success(result)));
    } catch (error, stack) {
      AppLog.instance.error(
        AppLogArea.metadata,
        'Liked tracks failed',
        error: error,
        stack: stack,
      );
      emit(state.copyWith(tracks: SectionState.error(error, state.tracks.data)));
      if (error.needsNotice) _notices.emit(Notice.error(error));
    } finally {
      _isLoading = false;
      _drainPending();
    }
  }

  void _drainPending() {
    if (!_pendingReload || isClosed) return;
    _pendingReload = false;
    if (!_library.hasMetadata) return;
    unawaited(load());
  }

  Future<void> loadMore() async {
    final current = state.tracks;
    if (current.isLoading) return;
    if (current.data.items.length >= current.data.total) return;

    emit(state.copyWith(tracks: SectionState.loading(current.data)));
    final offset = current.data.items.length;
    try {
      final next = await _library.savedTracks(offset: offset, limit: _pageSize);
      final combined = PaginatedResult<Track>(
        items: [...current.data.items, ...next.items],
        total: next.total,
        offset: offset,
        limit: _pageSize,
      );
      emit(state.copyWith(tracks: SectionState.success(combined)));
    } catch (error, stack) {
      AppLog.instance.error(
        AppLogArea.metadata,
        'Liked tracks load more failed',
        error: error,
        stack: stack,
      );
      emit(state.copyWith(tracks: SectionState.error(error, current.data)));
      if (error.needsNotice) _notices.emit(Notice.error(error));
    }
  }

  Future<bool> removeTrack(Track track) async {
    final current = state.tracks.data;
    if (!current.items.any((item) => item.id == track.id)) return false;
    final remaining = current.items
        .where((item) => item.id != track.id)
        .toList();
    emit(
      state.copyWith(
        tracks: SectionState.success(
          PaginatedResult<Track>(
            items: remaining,
            total: current.total - 1,
            offset: current.offset,
            limit: current.limit,
          ),
        ),
      ),
    );
    _skipNextTrackEvent = true;
    await _favorites.toggleTrack(track);
    if (_favorites.isTrackSaved(track.id)) {
      _skipNextTrackEvent = false;
      emit(state.copyWith(tracks: SectionState.success(current)));
      return false;
    }
    return true;
  }

  PendingSource? pendingSource() {
    final data = state.tracks.data;
    if (data.items.length >= data.total) return null;
    return PendingSource(
      loader: (offset) =>
          _library.savedTracks(offset: offset, limit: _pageSize),
      nextOffset: data.items.length,
      total: data.total,
    );
  }

  @override
  Future<void> close() async {
    await _savedMediaSubscription?.cancel();
    return super.close();
  }
}
