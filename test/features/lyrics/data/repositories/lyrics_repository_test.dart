import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/features/lyrics/data/repositories/lyrics_repository.dart';
import 'package:music_are/features/plugin/lyrics/data/services/lyrics_plugin_engine.dart';
import 'package:musicare_host_sdk/lyrics.dart';

class MockLyricsEngine extends Mock implements LyricsPluginEngine {}

void main() {
  const query = LyricsQuery(trackName: 'Song', artistName: 'Artist');
  const source = Lyrics(plainText: 'Hello');
  const translated = Lyrics(plainText: 'Ciao');

  late MockLyricsEngine engine;
  late LyricsRepository repository;

  setUp(() {
    engine = MockLyricsEngine();
    repository = LyricsRepository(engine);
  });

  test('hasPlugin follows the engine', () {
    when(() => engine.hasLyrics).thenReturn(true);
    expect(repository.hasPlugin, isTrue);

    when(() => engine.hasLyrics).thenReturn(false);
    expect(repository.hasPlugin, isFalse);
  });

  test('getLyrics delegates to the engine', () async {
    when(() => engine.getLyrics(query)).thenAnswer((_) async => source);

    expect(await repository.getLyrics(query), source);
  });

  test('translate delegates to the engine', () async {
    when(
      () => engine.translate(source, 'it'),
    ).thenAnswer((_) async => translated);

    expect(await repository.translate(source, 'it'), translated);
  });

  test('languages delegates to the engine', () async {
    when(() => engine.languages()).thenAnswer((_) async => ['it', 'en']);

    expect(await repository.languages(), ['it', 'en']);
  });
}
