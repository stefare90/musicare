import 'package:musicare_host_sdk/lyrics.dart' show Lyrics;

enum LyricsStatus {
  noPlugin,
  unsupported,
  loading,
  data,
  instrumental,
  empty,
  error,
}

const Object _unset = Object();

class LyricsState {
  final LyricsStatus status;
  final String? trackId;
  final Lyrics? lyrics;
  final Object? error;
  final bool synced;
  final String appLanguage;
  final List<String> languages;
  final String targetLanguage;
  final bool translationEnabled;
  final Lyrics? translation;
  final bool translationLoading;
  final Object? translationError;

  const LyricsState({
    required this.status,
    required this.appLanguage,
    required this.targetLanguage,
    this.trackId,
    this.lyrics,
    this.error,
    this.synced = false,
    this.languages = const [],
    this.translationEnabled = false,
    this.translation,
    this.translationLoading = false,
    this.translationError,
  });

  bool get canTranslate => languages.isNotEmpty;

  bool get showingTranslation => translationEnabled && translation != null;

  Lyrics? get displayedLyrics => showingTranslation ? translation : lyrics;

  LyricsState copyWith({
    LyricsStatus? status,
    Object? trackId = _unset,
    Object? lyrics = _unset,
    Object? error = _unset,
    bool? synced,
    String? appLanguage,
    List<String>? languages,
    String? targetLanguage,
    bool? translationEnabled,
    Object? translation = _unset,
    bool? translationLoading,
    Object? translationError = _unset,
  }) {
    return LyricsState(
      status: status ?? this.status,
      appLanguage: appLanguage ?? this.appLanguage,
      targetLanguage: targetLanguage ?? this.targetLanguage,
      trackId: identical(trackId, _unset) ? this.trackId : trackId as String?,
      lyrics: identical(lyrics, _unset) ? this.lyrics : lyrics as Lyrics?,
      error: identical(error, _unset) ? this.error : error,
      synced: synced ?? this.synced,
      languages: languages ?? this.languages,
      translationEnabled: translationEnabled ?? this.translationEnabled,
      translation: identical(translation, _unset)
          ? this.translation
          : translation as Lyrics?,
      translationLoading: translationLoading ?? this.translationLoading,
      translationError: identical(translationError, _unset)
          ? this.translationError
          : translationError,
    );
  }
}
