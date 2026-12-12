import 'package:music_are/features/plugin/lyrics/data/services/lyrics_plugin_engine.dart';
import 'package:musicare_host_sdk/lyrics.dart' show Lyrics, LyricsQuery;

class LyricsRepository {
  LyricsRepository(this._engine);

  final LyricsPluginEngine _engine;

  bool get hasPlugin => _engine.hasLyrics;

  Future<Lyrics> getLyrics(LyricsQuery query) => _engine.getLyrics(query);

  Future<Lyrics> translate(Lyrics source, String targetLanguage) =>
      _engine.translate(source, targetLanguage);

  Future<List<String>> languages() => _engine.languages();
}
