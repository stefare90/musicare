import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/router/app_routes.dart';
import 'package:music_are/core/services/screen_awake.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/core/services/preferences_service.dart';
import 'package:music_are/features/lyrics/data/repositories/lyrics_repository.dart';
import 'package:music_are/features/lyrics/presentation/pages/lyrics_page.dart';
import 'package:music_are/features/player/presentation/cubit/player_cubit.dart';
import 'package:music_are/features/player/presentation/cubit/player_state.dart';
import 'package:music_are/features/player/presentation/cubit/queue_state.dart';
import 'package:music_are/features/player/presentation/widgets/player_secondary_actions.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_manifest.dart';
import 'package:music_are/features/plugin/shared/presentation/cubit/plugin_session_cubit.dart';
import 'package:musicare_host_sdk/lyrics.dart';
import 'package:musicare_host_sdk/metadata.dart';

import '../../../../helpers/plugin_session_cubit_test_helpers.dart';

class MockPlayerCubit extends Mock implements PlayerCubit {}

class MockLyricsRepository extends Mock implements LyricsRepository {}

class MockPreferencesService extends Mock implements PreferencesService {}

class FakeScreenAwake implements ScreenAwake {
  bool enabled = false;

  @override
  Future<void> enable() async => enabled = true;

  @override
  Future<void> disable() async => enabled = false;
}

class RecordingNoticeBus extends NoticeBus {
  final List<Notice> emitted = [];

  @override
  void emit(Notice notice) => emitted.add(notice);
}

final lyricsManifest = PluginManifest(
  id: 'org.musicare.lyrics.lrclib',
  packageId: 'musicare_lyrics_lrclib_plugin',
  type: 'lyrics',
  name: 'LRCLIB Lyrics',
  version: '1.0.0',
  pluginSdkVersion: '1.0.0',
  author: 'MusicAre Team',
  description: 'Lyrics provider',
);

const lyrics = Lyrics(
  syncedLines: [LyricsLine(timeMs: 0, text: 'Hello')],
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

final track = Track(
  id: 't1',
  name: 'Song',
  externalUri: '',
  artists: const [Artist(id: 'a1', name: 'Artist', externalUri: '')],
  album: album,
  durationMs: 200000,
);

void main() {
  final sl = GetIt.instance;

  late RecordingNoticeBus bus;
  late MockPlayerCubit player;
  TestPluginSessionCubit? plugins;
  late MockLyricsRepository repository;
  late MockPreferencesService preferences;
  late FakeScreenAwake screenAwake;

  setUpAll(() {
    registerFallbackValue(lyrics);
    registerFallbackValue(Duration.zero);
    registerFallbackValue(track);
    registerFallbackValue(
      const LyricsQuery(trackName: 'Song', artistName: 'Artist'),
    );
  });

  setUp(() async {
    await sl.reset();
    bus = RecordingNoticeBus();
    sl.registerSingleton<NoticeBus>(bus);
    screenAwake = FakeScreenAwake();
    sl.registerSingleton<ScreenAwake>(screenAwake);
    repository = MockLyricsRepository();
    preferences = MockPreferencesService();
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
    when(() => repository.getLyrics(any())).thenAnswer((_) async => lyrics);

    player = MockPlayerCubit();
    when(
      () => player.state,
    ).thenReturn(
      PlayerState(
        queue: QueueState(tracks: [track], currentIndex: 0),
        position: const Duration(seconds: 1),
      ),
    );
    when(() => player.stream).thenAnswer((_) => const Stream.empty());
    when(() => player.seek(any())).thenAnswer((_) async {});
  });

  tearDown(() async {
    await plugins?.close();
    await bus.close();
    await sl.reset();
  });

  Widget host(TestPluginSessionCubit session) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<PluginSessionCubit>.value(value: session),
        BlocProvider<PlayerCubit>.value(value: player),
      ],
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) =>
                  Scaffold(body: PlayerSecondaryActions(track: track)),
            ),
            GoRoute(
              path: AppRoutes.lyrics,
              builder: (_, _) => const LyricsPage(),
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('without a lyrics plugin it offers to install one', (tester) async {
    plugins = buildTestPluginSessionCubit();

    await tester.pumpWidget(host(plugins!));
    await tester.tap(find.byIcon(Icons.lyrics_outlined));
    await tester.pump();

    final notice = bus.emitted.single as MessageNotice;
    expect(notice.message, 'No lyrics plugin installed.');
    expect(notice.action?.label, 'Install');
  });

  testWidgets('with a lyrics plugin it opens the lyrics page', (tester) async {
    plugins = buildTestPluginSessionCubit(
      lyrics: testRuntimeLoaded(lyricsManifest),
    );
    sl.registerSingleton<LyricsRepository>(repository);
    sl.registerSingleton<PreferencesService>(preferences);

    await tester.pumpWidget(host(plugins!));
    await tester.tap(find.byIcon(Icons.lyrics_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Lyrics'), findsOneWidget);
    expect(find.text('Song'), findsOneWidget);
    expect(find.text('Artist'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
  });
}
