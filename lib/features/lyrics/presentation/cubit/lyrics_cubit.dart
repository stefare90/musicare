import 'dart:async';

import 'package:music_are/core/cubit/safe_cubit.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/services/preferences_service.dart';
import 'package:music_are/features/lyrics/data/repositories/lyrics_repository.dart';
import 'package:music_are/features/lyrics/presentation/cubit/lyrics_state.dart';
import 'package:musicare_host_sdk/lyrics.dart'
    show Lyrics, LyricsQuery, LyricsUnsupportedException;
import 'package:musicare_host_sdk/metadata.dart' show Track;

class LyricsCubit extends SafeCubit<LyricsState> {
  LyricsCubit(
    this._repository,
    this._preferences, {
    required String appLanguage,
  }) : _appLanguage = appLanguage,
       _languageOverride = _preferences.getLyricsLanguage(),
       super(
         LyricsState(
           status: LyricsStatus.loading,
           targetLanguage: appLanguage,
           translationEnabled: _preferences.getLyricsTranslationEnabled(),
         ),
       );

  final LyricsRepository _repository;
  final PreferencesService _preferences;
  final String _appLanguage;

  String? _languageOverride;
  List<String>? _languages;
  final Map<String, Lyrics> _originals = {};
  final Map<String, Lyrics> _translations = {};
  Track? _track;
  int _request = 0;
  int _translationRequest = 0;

  Future<void> load(Track track, {bool force = false}) async {
    _track = track;
    if (!force &&
        state.trackId == track.id &&
        state.status != LyricsStatus.error) {
      return;
    }
    final request = ++_request;
    _translationRequest++;

    if (!_repository.hasPlugin) {
      _emitState(
        status: LyricsStatus.noPlugin,
        trackId: track.id,
        languages: state.languages,
        targetLanguage: state.targetLanguage,
      );
      return;
    }

    _emitState(
      status: LyricsStatus.loading,
      trackId: track.id,
      languages: state.languages,
      targetLanguage: state.targetLanguage,
    );

    final languages = _languages ?? await _fetchLanguages();
    if (isClosed || request != _request) return;
    final target = _resolveTarget(languages);

    final cached = force ? null : _originals[track.id];
    final Lyrics lyrics;
    if (cached != null) {
      lyrics = cached;
    } else {
      try {
        lyrics = await _repository.getLyrics(_queryOf(track));
        if (isClosed || request != _request) return;
        _originals[track.id] = lyrics;
      } on LyricsUnsupportedException catch (error, stack) {
        AppLog.instance.warn(
          AppLogArea.lyrics,
          'Lyrics unsupported for ${track.id}',
          error: error,
          stack: stack,
        );
        if (isClosed || request != _request) return;
        _emitState(
          status: LyricsStatus.unsupported,
          trackId: track.id,
          languages: languages,
          targetLanguage: target,
          error: error,
        );
        return;
      } catch (error, stack) {
        AppLog.instance.error(
          AppLogArea.lyrics,
          'Lyrics load failed for ${track.id}',
          error: error,
          stack: stack,
        );
        if (isClosed || request != _request) return;
        _emitState(
          status: LyricsStatus.error,
          trackId: track.id,
          languages: languages,
          targetLanguage: target,
          error: error,
        );
        return;
      }
    }

    _emitState(
      status: _statusOf(lyrics),
      trackId: track.id,
      languages: languages,
      targetLanguage: target,
      lyrics: lyrics,
    );

    if (state.translationEnabled && state.status == LyricsStatus.data) {
      unawaited(_translate());
    }
  }

  Future<void> setTranslationEnabled(bool enabled) async {
    if (state.translationEnabled == enabled) return;
    await _preferences.setLyricsTranslationEnabled(enabled);
    emit(
      state.copyWith(
        translationEnabled: enabled,
        translationLoading: false,
        translationError: null,
      ),
    );
    if (enabled) await _translate();
  }

  Future<void> setLanguage(String? language) async {
    if (language == null) {
      await _preferences.clearLyricsLanguage();
    } else {
      await _preferences.setLyricsLanguage(language);
    }
    _languageOverride = language;
    final languages = _languages ?? state.languages;
    final target = _resolveTarget(languages);
    emit(
      state.copyWith(
        targetLanguage: target,
        translation: null,
        translationLoading: false,
        translationError: null,
      ),
    );
    if (state.translationEnabled) await _translate();
  }

  Future<void> retry() async {
    final track = _track;
    if (track == null) return;
    _originals.remove(track.id);
    _translations.removeWhere((key, _) => key.startsWith('${track.id}|'));
    _languages = null;
    await load(track, force: true);
  }

  Future<void> retryTranslation() async {
    if (!state.translationEnabled) {
      await setTranslationEnabled(true);
      return;
    }
    await _translate(force: true);
  }

  void _emitState({
    required LyricsStatus status,
    required String? trackId,
    required List<String> languages,
    required String targetLanguage,
    Lyrics? lyrics,
    Object? error,
  }) {
    emit(
      LyricsState(
        status: status,
        targetLanguage: targetLanguage,
        trackId: trackId,
        lyrics: lyrics,
        error: error,
        languages: languages,
        translationEnabled: state.translationEnabled,
      ),
    );
  }

  bool _sameTranslation(Lyrics original, Lyrics translated) {
    if (original.syncedLines.isNotEmpty) {
      if (translated.syncedLines.length != original.syncedLines.length) {
        return false;
      }
      for (var i = 0; i < original.syncedLines.length; i++) {
        final source = original.syncedLines[i];
        final result = translated.syncedLines[i];
        if (source.timeMs != result.timeMs ||
            source.text.trim() != result.text.trim()) {
          return false;
        }
      }
      return true;
    }
    final source = original.plainText.trim();
    return source.isNotEmpty && source == translated.plainText.trim();
  }

  LyricsStatus _statusOf(Lyrics lyrics) {
    if (lyrics.syncedLines.isNotEmpty || lyrics.plainText.trim().isNotEmpty) {
      return LyricsStatus.data;
    }
    if (lyrics.instrumental) return LyricsStatus.instrumental;
    return LyricsStatus.empty;
  }

  Future<List<String>> _fetchLanguages() async {
    try {
      final languages = await _repository.languages();
      if (!isClosed) _languages = languages;
      return languages;
    } catch (error, stack) {
      AppLog.instance.warn(
        AppLogArea.lyrics,
        'Lyrics languages lookup failed',
        error: error,
        stack: stack,
      );
      if (!isClosed) _languages = const [];
      return const [];
    }
  }

  String _resolveTarget(List<String> languages) {
    final override = _languageOverride;
    if (override != null && languages.contains(override)) return override;
    if (languages.contains(_appLanguage)) return _appLanguage;
    if (languages.isNotEmpty) return languages.first;
    return _appLanguage;
  }

  LyricsQuery _queryOf(Track track) => LyricsQuery(
    trackName: track.name,
    artistName: track.artists.map((artist) => artist.name).join(', '),
    albumName: track.album.name,
    durationMs: track.durationMs,
  );

  Future<void> _translate({bool force = false}) async {
    final current = state;
    final original = current.lyrics;
    final trackId = current.trackId;
    final target = current.targetLanguage;
    if (current.status != LyricsStatus.data ||
        !current.translationEnabled ||
        original == null ||
        trackId == null ||
        !current.languages.contains(target)) {
      return;
    }

    final key = '$trackId|$target';
    final cached = force ? null : _translations[key];
    if (cached != null) {
      emit(
        current.copyWith(
          translation: _sameTranslation(original, cached) ? null : cached,
          translationLoading: false,
          translationError: null,
        ),
      );
      return;
    }

    final request = ++_translationRequest;
    emit(
      current.copyWith(
        translation: null,
        translationLoading: true,
        translationError: null,
      ),
    );
    try {
      final translated = await _repository.translate(original, target);
      _translations[key] = translated;
      if (isClosed || request != _translationRequest) return;
      final latest = state;
      if (latest.status != LyricsStatus.data ||
          !latest.translationEnabled ||
          latest.trackId != trackId ||
          latest.targetLanguage != target) {
        return;
      }
      emit(
        latest.copyWith(
          translation: _sameTranslation(original, translated)
              ? null
              : translated,
          translationLoading: false,
          translationError: null,
        ),
      );
    } catch (error, stack) {
      AppLog.instance.warn(
        AppLogArea.lyrics,
        'Lyrics translation failed ($trackId → $target)',
        error: error,
        stack: stack,
      );
      if (isClosed || request != _translationRequest) return;
      final latest = state;
      if (latest.trackId != trackId || latest.targetLanguage != target) return;
      emit(
        latest.copyWith(
          translationEnabled: false,
          translation: null,
          translationLoading: false,
          translationError: error,
        ),
      );
    }
  }
}
