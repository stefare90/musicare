import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:musicare_host_sdk/metadata.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/features/plugin/metadata/data/repositories/library_repository.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/core/widgets/media/icon_cover.dart';
import 'package:music_are/core/widgets/media/sliver_media_header.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_track_list.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_track_list_header.dart';
import 'package:music_are/core/widgets/skeletons/sliver_skeleton_track_list.dart';
import 'package:music_are/features/library/presentation/pages/liked_tracks_page.dart';
import 'package:music_are/features/player/data/models/pending_source.dart';
import 'package:music_are/features/player/presentation/cubit/player_cubit.dart';
import 'package:music_are/features/player/presentation/cubit/player_state.dart';
import 'package:music_are/features/plugin/metadata/data/services/metadata_plugin_engine.dart';
import 'package:music_are/features/plugin/metadata/presentation/cubit/user_cubit.dart';

import '../../../../helpers/metadata_plugin_test_helpers.dart';

import '../../../../helpers/error_presentation_test_helpers.dart';

class MockPluginEngine extends Mock implements MetadataPluginEngine {}

class MockMetadataPlugin extends Mock implements IMetadataPlugin {}

class MockUserService extends Mock implements IUser {}

class MockPlayerCubit extends Mock implements PlayerCubit {}

void main() {
  final sl = GetIt.instance;

  late MockPluginEngine engine;
  late MockMetadataPlugin metadata;
  late MockUserService user;
  late MockPlayerCubit playerCubit;
  late TestUserCubit userCubit;

  const album = Album(
    id: 'al1',
    name: 'Abbey Road',
    artists: [],
    releaseDate: '1969',
    externalUri: '',
    totalTracks: 2,
    albumType: AlbumType.album,
  );

  final track = Track(
    id: 't1',
    name: 'Come Together',
    externalUri: '',
    artists: [Artist(id: 'a1', name: 'The Beatles', externalUri: '')],
    album: album,
    durationMs: 1000,
  );

  final track2 = Track(
    id: 't2',
    name: 'Something',
    externalUri: '',
    artists: [Artist(id: 'a1', name: 'The Beatles', externalUri: '')],
    album: album,
    durationMs: 1000,
  );

  registerFallbackValue(track);
  registerFallbackValue(<Track>[]);

  setUp(() async {
    await sl.reset();
    registerTestErrorPresentation();
    engine = MockPluginEngine();
    metadata = MockMetadataPlugin();
    user = MockUserService();
    playerCubit = MockPlayerCubit();

    sl.registerLazySingleton<MetadataPluginEngine>(() => engine);
    sl.registerLazySingleton<NoticeBus>(() => NoticeBus());
    sl.registerLazySingleton<LibraryRepository>(() => LibraryRepository(engine));
    userCubit = TestUserCubit(testUserState());
    sl.registerLazySingleton<UserCubit>(() => userCubit);
    sl.registerLazySingleton<UserSavedMediaIndex>(() => sl<UserCubit>());
    sl.registerLazySingleton<UserFavorites>(() => sl<UserCubit>());

    when(() => playerCubit.state).thenReturn(const PlayerState());
    when(() => playerCubit.stream).thenAnswer((_) => const Stream.empty());
    when(
      () => playerCubit.playQueue(
        any(),
        index: any(named: 'index'),
        pending: any(named: 'pending'),
      ),
    ).thenAnswer((_) async {});
    when(() => playerCubit.toggleShuffle()).thenReturn(null);

    when(() => engine.hasMetadata).thenReturn(true);
    when(() => engine.metadata).thenReturn(metadata);
    when(() => metadata.user).thenReturn(user);
  });

  Widget buildTestableWidget() {
    return MultiBlocProvider(
      providers: [
        BlocProvider<PlayerCubit>.value(value: playerCubit),
        BlocProvider<UserCubit>.value(value: userCubit),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const LikedTracksPage(),
      ),
    );
  }

  void stubSavedTracks(PaginatedResult<Track> result) {
    when(
      () => user.savedTracks(
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => result);
  }

  testWidgets('renders the header with heart cover, count and actions', (
    tester,
  ) async {
    stubSavedTracks(
      PaginatedResult<Track>(
        items: [track],
        total: 1,
        offset: 0,
        limit: 20,
      ),
    );

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    expect(find.text('Come Together'), findsOneWidget);
    expect(find.text('Liked Songs'), findsNWidgets(2)); // header + AppBar
    expect(find.text('1 song'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byIcon(Icons.shuffle_rounded), findsOneWidget);

    final headerCovers = find.descendant(
      of: find.byType(SliverMediaHeader),
      matching: find.byType(IconCover),
    );
    final covers = tester.widgetList<IconCover>(headerCovers);
    expect(covers, hasLength(2)); // cover + blurred backdrop
    expect(
      covers.every((cover) => cover.icon == Icons.favorite_rounded),
      isTrue,
    );
    final clippedCover = find.descendant(
      of: find.byType(ClipRRect),
      matching: headerCovers,
    );
    expect(clippedCover, findsOneWidget);
    expect(tester.getSize(clippedCover), const Size(220, 220));
  });

  testWidgets('uses the plural count from the loaded total', (tester) async {
    stubSavedTracks(
      PaginatedResult<Track>(
        items: [track, track2],
        total: 2,
        offset: 0,
        limit: 20,
      ),
    );

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    expect(find.text('2 songs'), findsOneWidget);
    expect(find.text('Come Together'), findsOneWidget);
    expect(find.text('Something'), findsOneWidget);
  });

  testWidgets('play all starts the loaded tracks with the pending source', (
    tester,
  ) async {
    when(() => user.savedTracks(offset: 0, limit: 20)).thenAnswer(
      (_) async => PaginatedResult<Track>(
        items: [track],
        total: 2,
        offset: 0,
        limit: 20,
      ),
    );
    when(
      () => user.savedTracks(offset: 1, limit: 20),
    ).thenAnswer((_) async => throw Exception('load more failed'));

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();

    final captured = verify(
      () => playerCubit.playQueue(
        captureAny(),
        index: 0,
        pending: captureAny(named: 'pending'),
      ),
    ).captured;

    expect(captured[0], [track]);
    expect(captured[1], isA<PendingSource>());
    expect((captured[1] as PendingSource).nextOffset, 1);
  });

  testWidgets('shuffle starts the loaded tracks at once with pending source', (
    tester,
  ) async {
    when(() => user.savedTracks(offset: 0, limit: 20)).thenAnswer(
      (_) async => PaginatedResult<Track>(
        items: [track],
        total: 2,
        offset: 0,
        limit: 20,
      ),
    );
    when(
      () => user.savedTracks(offset: 1, limit: 20),
    ).thenAnswer((_) async => throw Exception('load more failed'));

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.shuffle_rounded));
    await tester.pumpAndSettle();

    final captured = verify(
      () => playerCubit.playQueue(
        captureAny(),
        index: 0,
        pending: captureAny(named: 'pending'),
      ),
    ).captured;

    expect(captured[0], [track]);
    expect(captured[1], isA<PendingSource>());
    expect((captured[1] as PendingSource).nextOffset, 1);
    verify(() => playerCubit.toggleShuffle()).called(1);
  });

  testWidgets('tapping a track plays the queue with the pending source', (
    tester,
  ) async {
    when(() => user.savedTracks(offset: 0, limit: 20)).thenAnswer(
      (_) async => PaginatedResult<Track>(
        items: [track],
        total: 2,
        offset: 0,
        limit: 20,
      ),
    );
    when(
      () => user.savedTracks(offset: 1, limit: 20),
    ).thenAnswer((_) async => throw Exception('load more failed'));

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Come Together'));
    await tester.pump();

    final captured = verify(
      () => playerCubit.playQueue(
        captureAny(),
        index: 0,
        pending: captureAny(named: 'pending'),
      ),
    ).captured;

    expect(captured[0], [track]);
    expect(captured[1], isA<PendingSource>());
    expect((captured[1] as PendingSource).nextOffset, 1);
  });

  testWidgets('track options offer Play Next and Add to Queue', (
    tester,
  ) async {
    stubSavedTracks(
      PaginatedResult<Track>(
        items: [track],
        total: 1,
        offset: 0,
        limit: 20,
      ),
    );
    when(() => playerCubit.insertNext(any())).thenAnswer((_) {});
    when(() => playerCubit.addToQueue(any())).thenAnswer((_) {});

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    expect(find.text('Play Next'), findsOneWidget);
    expect(find.text('Add to Queue'), findsOneWidget);

    await tester.tap(find.text('Play Next'));
    await tester.pumpAndSettle();
    verify(() => playerCubit.insertNext(track)).called(1);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to Queue'));
    await tester.pumpAndSettle();
    verify(() => playerCubit.addToQueue(track)).called(1);
  });

  testWidgets('shows a skeleton header placeholder and action row while loading', (
    tester,
  ) async {
    final completer = Completer<PaginatedResult<Track>>();
    when(
      () => user.savedTracks(
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => completer.future);

    await tester.pumpWidget(buildTestableWidget());
    await tester.pump();

    expect(find.byType(SliverSkeletonTrackList), findsOneWidget);
    expect(find.byType(SkeletonTrackListHeader), findsOneWidget);
    expect(
      tester.widget<SkeletonTrackList>(find.byType(SkeletonTrackList)).showActions,
      isTrue,
    );
    expect(find.text('- Songs'), findsOneWidget);
    expect(find.byType(IconCover), findsNWidgets(2));

    completer.complete(
      PaginatedResult<Track>(
        items: [track],
        total: 1,
        offset: 0,
        limit: 20,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Come Together'), findsOneWidget);
    expect(find.text('1 song'), findsOneWidget);
  });

  testWidgets('shows an empty state when there are no liked tracks', (
    tester,
  ) async {
    stubSavedTracks(
      const PaginatedResult<Track>(
        items: [],
        total: 0,
        offset: 0,
        limit: 20,
      ),
    );

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    expect(find.text('No liked songs yet'), findsOneWidget);
    expect(find.text('0 songs'), findsOneWidget);
  });

  testWidgets('shows the error with retry and recovers on retry', (
    tester,
  ) async {
    var calls = 0;
    when(
      () => user.savedTracks(
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw Exception('offline');
      return PaginatedResult<Track>(
        items: [track],
        total: 1,
        offset: 0,
        limit: 20,
      );
    });

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    expect(
      find.text('An unexpected error occurred: offline'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Come Together'), findsOneWidget);
    expect(find.text('1 song'), findsOneWidget);
  });

  testWidgets('loads the next page when the row skeleton triggers load more', (
    tester,
  ) async {
    when(() => user.savedTracks(offset: 0, limit: 20)).thenAnswer(
      (_) async => PaginatedResult<Track>(
        items: [track],
        total: 2,
        offset: 0,
        limit: 20,
      ),
    );
    when(() => user.savedTracks(offset: 1, limit: 20)).thenAnswer(
      (_) async => PaginatedResult<Track>(
        items: [track2],
        total: 2,
        offset: 1,
        limit: 20,
      ),
    );

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    verify(() => user.savedTracks(offset: 1, limit: 20)).called(1);
    expect(find.text('Come Together'), findsOneWidget);
    expect(find.text('Something'), findsOneWidget);
    expect(find.text('2 songs'), findsOneWidget);
  });

  testWidgets('swiping a track asks for confirmation first', (tester) async {
    stubSavedTracks(
      PaginatedResult<Track>(
        items: [track],
        total: 1,
        offset: 0,
        limit: 20,
      ),
    );

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    await tester.fling(
      find.text('Come Together'),
      const Offset(-500, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('Remove from favorites?'), findsOneWidget);
    expect(find.text('Come Together'), findsOneWidget);
    expect(userCubit.toggledTracks, isEmpty);
  });

  testWidgets('cancelling the swipe keeps the track', (tester) async {
    stubSavedTracks(
      PaginatedResult<Track>(
        items: [track],
        total: 1,
        offset: 0,
        limit: 20,
      ),
    );

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    await tester.fling(
      find.text('Come Together'),
      const Offset(-500, 0),
      1000,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Come Together'), findsOneWidget);
    expect(userCubit.toggledTracks, isEmpty);
  });

  testWidgets('confirming the swipe removes the track', (tester) async {
    stubSavedTracks(
      PaginatedResult<Track>(
        items: [track],
        total: 1,
        offset: 0,
        limit: 20,
      ),
    );

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    await tester.fling(
      find.text('Come Together'),
      const Offset(-500, 0),
      1000,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.text('Come Together'), findsNothing);
    expect(userCubit.toggledTracks, ['t1']);
  });
}
