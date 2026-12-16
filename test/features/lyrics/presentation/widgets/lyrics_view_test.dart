import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/core/services/preferences_service.dart';
import 'package:music_are/core/widgets/error_card.dart';
import 'package:music_are/core/widgets/skeletons/shimmer_box.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_lyrics.dart';
import 'package:music_are/features/lyrics/data/repositories/lyrics_repository.dart';
import 'package:music_are/features/lyrics/presentation/cubit/lyrics_cubit.dart';
import 'package:music_are/features/lyrics/presentation/errors/lyrics_error_table.dart';
import 'package:music_are/features/lyrics/presentation/widgets/lyrics_view.dart';
import 'package:music_are/features/lyrics/presentation/utils/lyrics_line_index.dart';
import 'package:music_are/features/player/presentation/cubit/player_cubit.dart';
import 'package:music_are/features/player/presentation/cubit/player_state.dart';
import 'package:music_are/features/player/presentation/cubit/queue_state.dart';
import 'package:musicare_host_sdk/lyrics.dart';
import 'package:musicare_host_sdk/metadata.dart';

import '../../../../helpers/error_presentation_test_helpers.dart';

class MockLyricsRepository extends Mock implements LyricsRepository {}

class MockPreferencesService extends Mock implements PreferencesService {}

class MockPlayerCubit extends Mock implements PlayerCubit {}

class RecordingNoticeBus extends NoticeBus {
  final List<Notice> emitted = [];

  @override
  void emit(Notice notice) => emitted.add(notice);
}

const syncedLyrics = Lyrics(
  syncedLines: [
    LyricsLine(timeMs: 0, text: 'Hello'),
    LyricsLine(timeMs: 4000, text: 'World'),
    LyricsLine(timeMs: 8000, text: 'Night'),
    LyricsLine(timeMs: 12000, text: 'Dawn'),
    LyricsLine(timeMs: 16000, text: 'Sun'),
  ],
);

const translatedLyrics = Lyrics(
  syncedLines: [
    LyricsLine(timeMs: 0, text: 'Ciao'),
    LyricsLine(timeMs: 4000, text: 'Mondo'),
    LyricsLine(timeMs: 8000, text: 'Notte'),
    LyricsLine(timeMs: 12000, text: 'Alba'),
    LyricsLine(timeMs: 16000, text: 'Sole'),
  ],
);

const plainLyrics = Lyrics(plainText: 'Plain second');

const instrumentalLyrics = Lyrics(instrumental: true);

const emptyLyrics = Lyrics();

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

void main() {
  final sl = GetIt.instance;

  late MockLyricsRepository repository;
  late RecordingNoticeBus bus;
  late MockPreferencesService preferences;
  late MockPlayerCubit player;
  late StreamController<PlayerState> playerEvents;
  late PlayerState playerState;
  LyricsCubit? cubit;

  setUpAll(() {
    registerFallbackValue(syncedLyrics);
    registerFallbackValue(
      const LyricsQuery(trackName: 'Song', artistName: 'Artist'),
    );
    registerFallbackValue(Duration.zero);
  });

  setUp(() async {
    await sl.reset();
    registerTestErrorPresentation();
    bus = RecordingNoticeBus();
    sl.registerSingleton<NoticeBus>(bus);
    repository = MockLyricsRepository();
    preferences = MockPreferencesService();
    player = MockPlayerCubit();
    playerEvents = StreamController<PlayerState>.broadcast();

    when(() => preferences.getLyricsLanguage()).thenReturn(null);
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(false);
    when(
      () => preferences.setLyricsTranslationEnabled(any()),
    ).thenAnswer((_) async => true);
    when(
      () => preferences.setLyricsLanguage(any()),
    ).thenAnswer((_) async => true);
    when(() => preferences.clearLyricsLanguage()).thenAnswer((_) async => true);
    when(() => repository.hasPlugin).thenReturn(true);
    when(() => repository.languages()).thenAnswer((_) async => ['en', 'it']);
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((_) async => syncedLyrics);

    playerState = PlayerState(
      queue: QueueState(tracks: [track('t1')], currentIndex: 0),
      position: const Duration(seconds: 5),
      duration: const Duration(seconds: 200),
    );
    when(() => player.state).thenReturn(playerState);
    when(() => player.stream).thenAnswer((_) => playerEvents.stream);
    when(() => player.seek(any())).thenAnswer((_) async {});
  });

  tearDown(() async {
    await playerEvents.close();
    await cubit?.close();
    await bus.close();
    await sl.reset();
  });

  LyricsCubit buildCubit() => LyricsCubit(
    repository,
    preferences,
    appLanguage: 'en',
  );

  Widget host(LyricsCubit lyricsCubit) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MultiBlocProvider(
          providers: [
            BlocProvider<PlayerCubit>.value(value: player),
            BlocProvider<LyricsCubit>.value(value: lyricsCubit),
          ],
          child: LyricsView(track: track('t1')),
        ),
      ),
    );
  }

  Future<void> pumpView(WidgetTester tester) async {
    cubit = buildCubit();
    await tester.pumpWidget(host(cubit!));
    await tester.pumpAndSettle();
  }

  void emitPlayer(PlayerState state) {
    playerState = state;
    when(() => player.state).thenReturn(state);
    playerEvents.add(state);
  }

  testWidgets('renders no header or translation button', (tester) async {
    await pumpView(tester);

    expect(find.text('Song · Artist'), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(PopupMenuButton<String>), findsNothing);
  });

  testWidgets('shows a lyrics skeleton starting at the center while loading', (
    tester,
  ) async {
    final pending = Completer<Lyrics>();
    when(() => repository.getLyrics(any())).thenAnswer((_) => pending.future);

    cubit = buildCubit();
    await tester.pumpWidget(host(cubit!));
    await tester.pump();

    expect(find.byType(SkeletonLyrics), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final screen = tester.getSize(find.byType(Scaffold));
    final bars = find.byType(ShimmerBox);
    expect(tester.getTopLeft(bars.first).dy, closeTo(screen.height / 2, 0.5));
    expect(tester.getBottomLeft(bars.last).dy, greaterThan(screen.height));
    expect(tester.getCenter(bars.first).dx, closeTo(screen.width / 2, 0.5));

    pending.complete(syncedLyrics);
    await tester.pumpAndSettle();

    expect(find.byType(SkeletonLyrics), findsNothing);
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('highlights the current synchronized line', (tester) async {
    await pumpView(tester);

    TextStyle styleOf(String text) =>
        tester.widget<Text>(find.text(text)).style!;

    final current = styleOf('World');
    final previous = styleOf('Hello');
    final far = styleOf('Dawn');
    final rest = styleOf('Sun');

    expect(current.fontWeight, FontWeight.w700);
    expect(previous.fontWeight, FontWeight.w700);
    expect(far.fontWeight, FontWeight.w700);
    expect(rest.fontWeight, FontWeight.w700);
    expect(current.fontSize, 26);
    expect(previous.fontSize, 18);
    expect(far.fontSize, 18);
    expect(rest.fontSize, 18);
    expect(current.height, closeTo(32 / 26, 0.001));
    expect(previous.height, closeTo(32 / 18, 0.001));
    expect(current.color, isNot(previous.color));

    final currentBox = tester.widget<FractionallySizedBox>(
      find
          .ancestor(
            of: find.text('World'),
            matching: find.byType(FractionallySizedBox),
          )
          .first,
    );
    final restBox = tester.widget<FractionallySizedBox>(
      find
          .ancestor(
            of: find.text('Hello'),
            matching: find.byType(FractionallySizedBox),
          )
          .first,
    );
    expect(currentBox.widthFactor, 1.0);
    expect(restBox.widthFactor, closeTo(18 / 26, 0.001));
  });

  testWidgets('tapping a line seeks only for the current track', (tester) async {
    await pumpView(tester);

    await tester.tap(find.text('World'));
    await tester.pump();

    verify(() => player.seek(const Duration(seconds: 4))).called(1);
  });

  testWidgets('follows a track change and reloads the lyrics', (tester) async {
    when(() => repository.getLyrics(any())).thenAnswer((invocation) async {
      final query = invocation.positionalArguments.first as LyricsQuery;
      return query.trackName == 'Second' ? plainLyrics : syncedLyrics;
    });
    await pumpView(tester);

    emitPlayer(
      PlayerState(
        queue: QueueState(tracks: [track('t2', name: 'Second')], currentIndex: 0),
        position: const Duration(seconds: 5),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Plain second'), findsOneWidget);
    expect(find.text('Hello'), findsNothing);
  });

  testWidgets('shows the instrumental state', (tester) async {
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((_) async => instrumentalLyrics);

    await pumpView(tester);

    expect(find.text('Instrumental track'), findsOneWidget);
  });

  testWidgets('shows the empty state centered in the page', (tester) async {
    when(() => repository.getLyrics(any())).thenAnswer((_) async => emptyLyrics);

    await pumpView(tester);

    final message = find.text('No lyrics found for this track');
    expect(message, findsOneWidget);
    final column = find
        .ancestor(of: message, matching: find.byType(Column))
        .first;
    final screen = tester.getSize(find.byType(Scaffold));
    expect(tester.getCenter(column).dx, closeTo(screen.width / 2, 0.5));
    expect(tester.getCenter(column).dy, closeTo(screen.height / 2, 1.0));
  });

  testWidgets('shows the no-plugin state', (tester) async {
    when(() => repository.hasPlugin).thenReturn(false);

    await pumpView(tester);

    expect(find.text('No lyrics plugin installed.'), findsOneWidget);
    verifyNever(() => repository.getLyrics(any()));
  });

  testWidgets('shows a retryable error and retries the fetch', (tester) async {
    when(
      () => repository.getLyrics(any()),
    ).thenAnswer((_) async => throw const LyricsTransportException('offline'));
    await pumpView(tester);

    expect(find.byType(ErrorCard), findsOneWidget);
    expect(find.text('Network error occurred: offline'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    when(() => repository.getLyrics(any())).thenAnswer((_) async => syncedLyrics);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('shows the translated lyrics', (tester) async {
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    when(
      () => repository.translate(syncedLyrics, 'en'),
    ).thenAnswer((_) async => translatedLyrics);

    await pumpView(tester);

    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('Ciao'), findsOneWidget);

    final original = tester.widget<Text>(find.text('Hello')).style!;
    final translated = tester.widget<Text>(find.text('Ciao')).style!;
    expect(original.fontWeight, FontWeight.w700);
    expect(translated.fontWeight, FontWeight.w400);
    expect(translated.fontSize, lessThan(original.fontSize!));
    expect(translated.color, isNot(original.color));
  });

  testWidgets('a failed translation keeps the original readable', (tester) async {
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    when(
      () => repository.translate(any(), any()),
    ).thenAnswer((_) async => throw Exception('translate offline'));

    await pumpView(tester);

    expect(find.text('Translation failed'), findsNothing);
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('World'), findsOneWidget);

    final notice = bus.emitted.single as ErrorNotice;
    final failure = notice.error as LyricsTranslationFailure;
    expect(failure.onRetry, isNotNull);

    when(
      () => repository.translate(any(), any()),
    ).thenAnswer((_) async => translatedLyrics);
    failure.onRetry!();
    await tester.pumpAndSettle();

    expect(find.text('Ciao'), findsOneWidget);
  });

  testWidgets('resets the scroll when a new track starts before the first line', (
    tester,
  ) async {
    final longLyrics = Lyrics(
      syncedLines: List.generate(
        30,
        (i) => LyricsLine(timeMs: 2000 + i * 2000, text: 'Line $i'),
      ),
    );
    when(() => repository.getLyrics(any())).thenAnswer((_) async => longLyrics);
    playerState = PlayerState(
      queue: QueueState(tracks: [track('t1')], currentIndex: 0),
      position: const Duration(seconds: 50),
      duration: const Duration(seconds: 200),
    );
    when(() => player.state).thenReturn(playerState);
    await pumpView(tester);

    double pixels() => tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -10000));
    await tester.pumpAndSettle();
    expect(pixels(), greaterThan(0));

    emitPlayer(
      PlayerState(
        queue: QueueState(tracks: [track('t2', name: 'Second')], currentIndex: 0),
        position: Duration.zero,
        duration: const Duration(seconds: 200),
      ),
    );
    await tester.pumpAndSettle();

    expect(pixels(), 0);
  });

  testWidgets('starts plain lyrics at mid-screen with synced spacing', (
    tester,
  ) async {
    const plain = Lyrics(plainText: 'First line\n\nSecond line');
    when(() => repository.getLyrics(any())).thenAnswer((_) async => plain);

    await pumpView(tester);

    final screen = tester.getSize(find.byType(Scaffold));
    final first = find.text('First line');
    expect(
      tester.getTopLeft(first).dy,
      closeTo(screen.height / 2 + 10.0, 0.5),
    );
  });

  testWidgets('hides a plain translation with a different line count', (
    tester,
  ) async {
    const original = Lyrics(plainText: 'First line\n\nSecond line');
    const translated = Lyrics(plainText: 'Prima riga');
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    when(() => repository.getLyrics(any())).thenAnswer((_) async => original);
    when(
      () => repository.translate(any(), any()),
    ).thenAnswer((_) async => translated);

    await pumpView(tester);

    expect(find.text('First line'), findsOneWidget);
    expect(find.text('Second line'), findsOneWidget);
    expect(find.text('Prima riga'), findsNothing);
  });

  testWidgets('renders the plain translation line by line', (tester) async {
    const original = Lyrics(plainText: 'First line\n\nSecond line');
    const translated = Lyrics(plainText: 'Prima riga\n\nSeconda riga');
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    when(() => repository.getLyrics(any())).thenAnswer((_) async => original);
    when(
      () => repository.translate(any(), any()),
    ).thenAnswer((_) async => translated);

    await pumpView(tester);

    expect(find.text('First line'), findsOneWidget);
    expect(find.text('Prima riga'), findsOneWidget);
    expect(find.text('Second line'), findsOneWidget);
    expect(find.text('Seconda riga'), findsOneWidget);

    final firstTop = tester.getTopLeft(find.text('First line')).dy;
    final firstTranslationTop = tester.getTopLeft(find.text('Prima riga')).dy;
    final secondTop = tester.getTopLeft(find.text('Second line')).dy;
    expect(firstTranslationTop, greaterThan(firstTop));
    expect(firstTranslationTop, lessThan(secondTop));

    final originalStyle = tester.widget<Text>(find.text('First line')).style!;
    final translationStyle = tester.widget<Text>(
      find.text('Prima riga'),
    ).style!;
    expect(originalStyle.fontWeight, FontWeight.w700);
    expect(translationStyle.fontWeight, FontWeight.w400);
    expect(translationStyle.fontSize, lessThan(originalStyle.fontSize!));
  });

  test('maps a playback position to the current line', () {
    expect(
      lyricsLineIndexAt(syncedLyrics.syncedLines, const Duration(seconds: 3)),
      0,
    );
    expect(
      lyricsLineIndexAt(syncedLyrics.syncedLines, const Duration(seconds: 5)),
      1,
    );
    expect(
      lyricsLineIndexAt(syncedLyrics.syncedLines, Duration.zero),
      0,
    );
    expect(
      lyricsLineIndexAt(syncedLyrics.syncedLines, const Duration(seconds: 9)),
      2,
    );
    expect(
      lyricsLineIndexAt(syncedLyrics.syncedLines, const Duration(seconds: 13)),
      3,
    );
    expect(
      lyricsLineIndexAt(syncedLyrics.syncedLines, const Duration(seconds: 17)),
      4,
    );
  });
}
