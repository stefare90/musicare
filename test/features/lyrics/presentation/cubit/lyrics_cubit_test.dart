import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/services/preferences_service.dart';
import 'package:music_are/features/lyrics/data/repositories/lyrics_repository.dart';
import 'package:music_are/features/lyrics/presentation/cubit/lyrics_cubit.dart';
import 'package:music_are/features/lyrics/presentation/cubit/lyrics_state.dart';
import 'package:musicare_host_sdk/lyrics.dart';
import 'package:musicare_host_sdk/metadata.dart';

class MockLyricsRepository extends Mock implements LyricsRepository {}

class MockPreferencesService extends Mock implements PreferencesService {}

const syncedLyrics = Lyrics(
  syncedLines: [
    LyricsLine(timeMs: 0, text: 'Hello'),
    LyricsLine(timeMs: 4000, text: 'World'),
  ],
);

const plainLyrics = Lyrics(plainText: 'Hello');

const instrumentalLyrics = Lyrics(instrumental: true);

const emptyLyrics = Lyrics();

const translatedLyrics = Lyrics(
  syncedLines: [
    LyricsLine(timeMs: 0, text: 'Ciao'),
    LyricsLine(timeMs: 4000, text: 'Mondo'),
  ],
);

const album = Album(
  id: 'al1',
  name: 'Album',
  artists: [],
  releaseDate: '',
  externalUri: '',
  totalTracks: 1,
  albumType: AlbumType.album,
);

Track track(String id, {String name = 'Song'}) => Track(
  id: id,
  name: name,
  externalUri: '',
  artists: const [Artist(id: 'a1', name: 'Artist', externalUri: '')],
  album: album,
  durationMs: 200000,
);

const query = LyricsQuery(
  trackName: 'Song',
  artistName: 'Artist',
  albumName: 'Album',
  durationMs: 200000,
);

void main() {
  setUpAll(() {
    registerFallbackValue(syncedLyrics);
    registerFallbackValue(query);
    registerFallbackValue('en');
  });

  late MockLyricsRepository repository;
  late MockPreferencesService preferences;

  setUp(() {
    repository = MockLyricsRepository();
    preferences = MockPreferencesService();
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(false);
    when(() => preferences.getLyricsLanguage()).thenReturn(null);
    when(
      () => preferences.setLyricsTranslationEnabled(any()),
    ).thenAnswer((_) async => true);
    when(
      () => preferences.setLyricsLanguage(any()),
    ).thenAnswer((_) async => true);
    when(() => preferences.clearLyricsLanguage()).thenAnswer((_) async => true);
    when(() => repository.hasPlugin).thenReturn(true);
    when(() => repository.languages()).thenAnswer((_) async => ['en', 'it']);
  });

  LyricsCubit build({String appLanguage = 'en'}) =>
      LyricsCubit(repository, preferences, appLanguage: appLanguage);

  Future<LyricsCubit> loaded(
    Lyrics lyrics, {
    String appLanguage = 'en',
    String? language,
    bool translation = false,
  }) async {
    when(() => preferences.getLyricsLanguage()).thenReturn(language);
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(translation);
    when(() => repository.getLyrics(any())).thenAnswer((_) async => lyrics);
    final cubit = build(appLanguage: appLanguage);
    await cubit.load(track('t1'));
    return cubit;
  }

  test('without a plugin it answers noPlugin and never calls the engine', () async {
    when(() => repository.hasPlugin).thenReturn(false);
    final cubit = build();

    await cubit.load(track('t1'));

    expect(cubit.state.status, LyricsStatus.noPlugin);
    expect(cubit.state.trackId, 't1');
    verifyNever(() => repository.getLyrics(any()));
    verifyNever(() => repository.languages());

    await cubit.close();
  });

  test('loads synchronized lyrics and resolves the app language', () async {
    final cubit = await loaded(syncedLyrics);

    expect(cubit.state.status, LyricsStatus.data);
    expect(cubit.state.lyrics, syncedLyrics);
    expect(cubit.state.lyrics!.syncedLines, isNotEmpty);
    expect(cubit.state.targetLanguage, 'en');
    expect(cubit.state.languages, ['en', 'it']);
    verify(() => repository.getLyrics(query)).called(1);

    await cubit.close();
  });

  test('falls back to plain text when there are no synchronized lines', () async {
    final cubit = await loaded(plainLyrics);

    expect(cubit.state.status, LyricsStatus.data);
    expect(cubit.state.lyrics, plainLyrics);
    expect(cubit.state.lyrics!.syncedLines, isEmpty);

    await cubit.close();
  });

  test('reports instrumental tracks separately', () async {
    final cubit = await loaded(instrumentalLyrics);

    expect(cubit.state.status, LyricsStatus.instrumental);

    await cubit.close();
  });

  test('reports a provider with nothing to show as empty', () async {
    final cubit = await loaded(emptyLyrics);

    expect(cubit.state.status, LyricsStatus.empty);

    await cubit.close();
  });

  test('maps an unsupported answer to its own state', () async {
    final log = AppLog.instance..clear();
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((_) async => throw const LyricsUnsupportedException('none'));
    final cubit = build();

    await cubit.load(track('t1'));

    expect(cubit.state.status, LyricsStatus.unsupported);
    expect(log.snapshot().single.level, AppLogLevel.warn);

    await cubit.close();
  });

  test('keeps a load failure retryable', () async {
    final log = AppLog.instance..clear();
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((_) async => throw Exception('offline'));
    final cubit = build();

    await cubit.load(track('t1'));

    expect(cubit.state.status, LyricsStatus.error);
    expect(cubit.state.error, isNotNull);
    expect(log.snapshot().single.level, AppLogLevel.error);

    when(() => repository.getLyrics(any())).thenAnswer((_) async => syncedLyrics);
    await cubit.retry();

    expect(cubit.state.status, LyricsStatus.data);
    expect(cubit.state.lyrics, syncedLyrics);
    verify(() => repository.getLyrics(any())).called(2);

    await cubit.close();
  });

  test('caches one fetch per track inside the page', () async {
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((_) async => syncedLyrics);
    final cubit = build();

    await cubit.load(track('t1'));
    await cubit.load(track('t2'));
    await cubit.load(track('t1'));

    verify(() => repository.getLyrics(any())).called(2);
    expect(cubit.state.trackId, 't1');

    await cubit.close();
  });

  test('follows a track change', () async {
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((invocation) async {
      final asked = invocation.positionalArguments.first as LyricsQuery;
      return asked.trackName == 'Second' ? plainLyrics : syncedLyrics;
    });
    final cubit = build();

    await cubit.load(track('t1'));
    await cubit.load(track('t2', name: 'Second'));

    expect(cubit.state.trackId, 't2');
    expect(cubit.state.lyrics, plainLyrics);

    await cubit.close();
  });

  test('translates on demand and keeps the original readable', () async {
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((_) async => syncedLyrics);
    when(
      () => repository.translate(syncedLyrics, 'en'),
    ).thenAnswer((_) async => translatedLyrics);
    final cubit = build();

    await cubit.load(track('t1'));
    await pumpEventQueue();

    expect(cubit.state.translation, translatedLyrics);
    expect(cubit.state.translationEnabled, isTrue);

    await cubit.setTranslationEnabled(false);
    expect(cubit.state.translationEnabled, isFalse);
    expect(cubit.state.lyrics, syncedLyrics);

    await cubit.setTranslationEnabled(true);
    expect(cubit.state.translationEnabled, isTrue);
    verify(() => repository.translate(syncedLyrics, 'en')).called(1);

    await cubit.close();
  });

  test('hides a translation identical to the original synced lyrics', () async {
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((_) async => syncedLyrics);
    when(
      () => repository.translate(any(), any()),
    ).thenAnswer((_) async => syncedLyrics);
    final cubit = build();

    await cubit.load(track('t1'));
    await pumpEventQueue();

    expect(cubit.state.translationEnabled, isTrue);
    expect(cubit.state.translation, isNull);
    expect(cubit.state.translationError, isNull);
    verify(() => repository.translate(syncedLyrics, 'en')).called(1);

    await cubit.close();
  });

  test('hides a translation identical to the original plain lyrics', () async {
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((_) async => plainLyrics);
    when(
      () => repository.translate(any(), any()),
    ).thenAnswer((_) async => plainLyrics);
    final cubit = build();

    await cubit.load(track('t1'));
    await pumpEventQueue();

    expect(cubit.state.translationEnabled, isTrue);
    expect(cubit.state.translation, isNull);
    expect(cubit.state.translationError, isNull);

    await cubit.close();
  });

  test('a failed translation leaves the original and can be retried', () async {
    final log = AppLog.instance..clear();
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((_) async => syncedLyrics);
    when(
      () => repository.translate(any(), any()),
    ).thenAnswer((_) async => throw Exception('translate offline'));
    final cubit = build();

    await cubit.load(track('t1'));
    await pumpEventQueue();

    expect(cubit.state.status, LyricsStatus.data);
    expect(cubit.state.translationError, isNotNull);
    expect(cubit.state.translationEnabled, isFalse);
    expect(cubit.state.translation, isNull);
    expect(cubit.state.lyrics, syncedLyrics);
    expect(log.snapshot().last.level, AppLogLevel.warn);

    when(
      () => repository.translate(syncedLyrics, 'en'),
    ).thenAnswer((_) async => translatedLyrics);
    await cubit.retryTranslation();

    expect(cubit.state.translationError, isNull);
    expect(cubit.state.translation, translatedLyrics);
    expect(cubit.state.translationEnabled, isTrue);

    await cubit.close();
  });

  test('persists the language override and translates to it', () async {
    when(() => preferences.getLyricsLanguage()).thenReturn('it');
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((_) async => syncedLyrics);
    when(
      () => repository.translate(syncedLyrics, 'it'),
    ).thenAnswer((_) async => translatedLyrics);
    when(
      () => repository.translate(syncedLyrics, 'en'),
    ).thenAnswer((_) async => syncedLyrics);
    final cubit = build();

    await cubit.load(track('t1'));
    await pumpEventQueue();

    expect(cubit.state.targetLanguage, 'it');
    verify(() => repository.translate(syncedLyrics, 'it')).called(1);

    await cubit.setLanguage(null);
    expect(cubit.state.targetLanguage, 'en');
    verify(() => preferences.clearLyricsLanguage()).called(1);

    await cubit.close();
  });

  test('an unsupported override falls back to the app language', () async {
    final cubit = await loaded(syncedLyrics, language: 'fr');

    expect(cubit.state.targetLanguage, 'en');

    await cubit.close();
  });

  test('an unsupported app language falls back to the first target', () async {
    final cubit = await loaded(syncedLyrics, appLanguage: 'de');

    expect(cubit.state.targetLanguage, 'en');

    await cubit.close();
  });

  test('a provider without languages offers no translation', () async {
    when(() => repository.languages()).thenAnswer((_) async => []);
    final cubit = await loaded(syncedLyrics);

    expect(cubit.state.canTranslate, isFalse);
    await cubit.setTranslationEnabled(true);

    verifyNever(() => repository.translate(any(), any()));
    await cubit.close();
  });

  test('a languages failure does not hide the lyrics', () async {
    final log = AppLog.instance..clear();
    when(
      () => repository.languages(),
    ).thenAnswer((_) async => throw Exception('languages offline'));
    final cubit = await loaded(syncedLyrics);

    expect(cubit.state.status, LyricsStatus.data);
    expect(cubit.state.languages, isEmpty);
    expect(log.snapshot().single.level, AppLogLevel.warn);
    expect(log.snapshot().single.message, 'Lyrics languages lookup failed');

    await cubit.close();
  });
}
