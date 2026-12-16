import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/core/services/preferences_service.dart';
import 'package:music_are/core/services/screen_awake.dart';
import 'package:music_are/features/lyrics/data/repositories/lyrics_repository.dart';
import 'package:music_are/features/lyrics/presentation/pages/lyrics_page.dart';
import 'package:music_are/features/lyrics/presentation/widgets/lyrics_track_pill.dart';
import 'package:music_are/features/lyrics/presentation/widgets/lyrics_translation_button.dart';
import 'package:music_are/features/lyrics/presentation/widgets/lyrics_view.dart';
import 'package:music_are/features/player/presentation/cubit/player_cubit.dart';
import 'package:music_are/features/player/presentation/cubit/player_state.dart';
import 'package:music_are/features/player/presentation/cubit/queue_state.dart';
import 'package:musicare_host_sdk/lyrics.dart';
import 'package:musicare_host_sdk/metadata.dart';

class MockLyricsRepository extends Mock implements LyricsRepository {}

class MockPreferencesService extends Mock implements PreferencesService {}

class MockPlayerCubit extends Mock implements PlayerCubit {}

class FakeScreenAwake implements ScreenAwake {
  bool enabled = false;

  @override
  Future<void> enable() async => enabled = true;

  @override
  Future<void> disable() async => enabled = false;
}

const syncedLyrics = Lyrics(
  syncedLines: [
    LyricsLine(timeMs: 0, text: 'Hello'),
    LyricsLine(timeMs: 4000, text: 'World'),
    LyricsLine(timeMs: 8000, text: 'Night'),
  ],
);

const translatedLyrics = Lyrics(
  syncedLines: [
    LyricsLine(timeMs: 0, text: 'Ciao'),
    LyricsLine(timeMs: 4000, text: 'Mondo'),
    LyricsLine(timeMs: 8000, text: 'Notte'),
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

void main() {
  final sl = GetIt.instance;

  late MockLyricsRepository repository;
  late MockPreferencesService preferences;
  late MockPlayerCubit player;
  late StreamController<PlayerState> playerEvents;
  late PlayerState playerState;

  setUpAll(() {
    registerFallbackValue(syncedLyrics);
    registerFallbackValue(translatedLyrics);
    registerFallbackValue(
      const LyricsQuery(trackName: 'Song', artistName: 'Artist'),
    );
    registerFallbackValue(Duration.zero);
  });

  setUp(() async {
    await sl.reset();
    sl.registerSingleton<NoticeBus>(NoticeBus());
    sl.registerSingleton<ScreenAwake>(FakeScreenAwake());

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
    when(() => repository.getLyrics(any())).thenAnswer((_) async => syncedLyrics);
    when(
      () => repository.translate(any(), any()),
    ).thenAnswer((_) async => translatedLyrics);

    sl.registerSingleton<LyricsRepository>(repository);
    sl.registerSingleton<PreferencesService>(preferences);

    playerState = PlayerState(
      queue: QueueState(tracks: [track('t1')], currentIndex: 0),
      position: const Duration(seconds: 1),
    );
    when(() => player.state).thenReturn(playerState);
    when(() => player.stream).thenAnswer((_) => playerEvents.stream);
    when(() => player.seek(any())).thenAnswer((_) async {});
  });

  tearDown(() async {
    await playerEvents.close();
    await sl.reset();
  });

  Widget host() {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BlocProvider<PlayerCubit>.value(
        value: player,
        child: const LyricsPage(),
      ),
    );
  }

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
  }

  testWidgets('shows the track pill under the AppBar and the FAB bottom-right', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Lyrics'), findsOneWidget);
    expect(find.text('Song'), findsOneWidget);
    expect(find.text('Artist'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
    expect(find.byType(LyricsTrackPill), findsOneWidget);
    expect(find.byType(LyricsTranslationButton), findsOneWidget);

    final trackDecoration = tester
        .widget<Container>(
          find
              .descendant(
                of: find.byType(LyricsTrackPill),
                matching: find.byType(Container),
              )
              .first,
        )
        .decoration! as BoxDecoration;
    expect(trackDecoration.border, isNull);

    final screen = tester.getSize(find.byType(Scaffold));
    final track = find.byType(LyricsTrackPill);
    expect(
      tester.getTopLeft(track).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.byType(AppBar)).dy),
    );
    expect(tester.getCenter(track).dx, closeTo(screen.width / 2, 0.5));
    expect(
      tester.getTopLeft(find.byType(LyricsView)).dy,
      lessThanOrEqualTo(tester.getTopLeft(track).dy),
    );
    final translation = find.byType(LyricsTranslationButton);
    expect(
      tester.getBottomRight(translation).dx,
      closeTo(screen.width - 16, 0.5),
    );
    expect(
      tester.getBottomRight(translation).dy,
      closeTo(screen.height - 16, 0.5),
    );

    expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
    expect(find.byIcon(Icons.pause_rounded), findsNothing);
    expect(find.byIcon(Icons.skip_next_rounded), findsNothing);
    expect(find.byIcon(Icons.skip_previous_rounded), findsNothing);
    expect(
      find.ancestor(of: find.text('Song'), matching: find.byType(InkWell)),
      findsNothing,
    );
  });

  testWidgets('hides the translation FAB when the plugin has no languages', (
    tester,
  ) async {
    when(() => repository.languages()).thenAnswer((_) async => []);
    await pumpPage(tester);

    expect(find.byType(LyricsTranslationButton), findsNothing);
    expect(find.byType(PopupMenuButton<String>), findsNothing);
    expect(find.byType(LyricsTrackPill), findsOneWidget);
    expect(find.text('Song'), findsOneWidget);
    expect(find.text('Artist'), findsOneWidget);

    final screen = tester.getSize(find.byType(Scaffold));
    expect(
      tester.getCenter(find.byType(LyricsTrackPill)).dx,
      closeTo(screen.width / 2, 0.5),
    );
  });

  testWidgets('keeps the track pill centered with a long title', (
    tester,
  ) async {
    const longTitle =
        'A Very Long Song Title That Should Be Truncated Without Overflowing';
    playerState = PlayerState(
      queue: QueueState(tracks: [track('t1', name: longTitle)], currentIndex: 0),
      position: const Duration(seconds: 1),
    );
    when(() => player.state).thenReturn(playerState);

    await pumpPage(tester);

    expect(tester.takeException(), isNull);
    final screen = tester.getSize(find.byType(Scaffold));
    final trackPill = find.byType(LyricsTrackPill);
    expect(tester.getCenter(trackPill).dx, closeTo(screen.width / 2, 0.5));
    expect(
      tester.getSize(trackPill).width,
      lessThanOrEqualTo(screen.width - 32),
    );
    final title = tester.widget<Text>(find.text(longTitle));
    expect(title.maxLines, 1);
    expect(title.overflow, TextOverflow.ellipsis);
  });

  testWidgets('changes the target language from the FAB selector', (
    tester,
  ) async {
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    await pumpPage(tester);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Italian'));
    await tester.pumpAndSettle();

    expect(find.text('IT'), findsOneWidget);
    verify(() => repository.translate(syncedLyrics, 'it')).called(1);
    verify(() => preferences.setLyricsLanguage('it')).called(1);
  });

  testWidgets('None turns the translation off with the track pill background', (
    tester,
  ) async {
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    await pumpPage(tester);
    expect(find.text('EN'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('None'));
    await tester.pumpAndSettle();

    expect(find.text('EN'), findsNothing);
    expect(find.byType(LyricsTranslationButton), findsOneWidget);
    final decoration = tester
        .widget<AnimatedContainer>(
          find.descendant(
            of: find.byType(LyricsTranslationButton),
            matching: find.byType(AnimatedContainer),
          ),
        )
        .decoration! as BoxDecoration;
    final scheme = Theme.of(
      tester.element(find.byType(LyricsTranslationButton)),
    ).colorScheme;
    expect(decoration.color, scheme.surfaceContainerHigh);
    expect(decoration.border, isNull);
    expect(decoration.boxShadow, isNull);
    verify(() => preferences.setLyricsTranslationEnabled(false)).called(1);
  });

  testWidgets('uses a compact spinner while translating', (tester) async {
    final pending = Completer<Lyrics>();
    when(() => preferences.getLyricsTranslationEnabled()).thenReturn(true);
    when(
      () => repository.translate(any(), any()),
    ).thenAnswer((_) => pending.future);

    await tester.pumpWidget(host());
    await tester.pump();
    await tester.pump();

    expect(find.text('Hello'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    pending.complete(translatedLyrics);
    await tester.pumpAndSettle();

    expect(find.text('EN'), findsOneWidget);
  });
}
