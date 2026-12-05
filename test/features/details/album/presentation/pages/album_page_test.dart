import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../helpers/metadata_plugin_test_helpers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:musicare_host_sdk/auth.dart';
import 'package:musicare_host_sdk/metadata.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/features/plugin/metadata/data/repositories/media_repository.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/features/details/album/presentation/pages/album_page.dart';
import 'package:music_are/core/widgets/skeletons/shimmer_box.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_track_list_header.dart';
import 'package:music_are/features/player/data/models/pending_source.dart';
import 'package:music_are/features/player/presentation/cubit/player_cubit.dart';
import 'package:music_are/features/player/presentation/cubit/player_state.dart';
import 'package:music_are/features/plugin/metadata/presentation/cubit/user_cubit.dart';
import 'package:music_are/features/plugin/metadata/data/services/metadata_plugin_engine.dart';

import '../../../../../helpers/error_presentation_test_helpers.dart';

class MockPluginEngine extends Mock implements MetadataPluginEngine {}

class MockMetadataPlugin extends Mock implements IMetadataPlugin {}

class MockAlbumService extends Mock implements IAlbum {}

class MockPlayerCubit extends Mock implements PlayerCubit {}

class MockAuthService extends Mock implements IAuth {}

void main() {
  final sl = GetIt.instance;

  late MockPluginEngine mockEngine;
  late MockMetadataPlugin mockMetadata;
  late MockAlbumService mockAlbum;
  late MockPlayerCubit mockPlayerCubit;

  final testAlbum = Album(
    id: 'al1',
    name: 'Abbey Road',
    artists: [Artist(id: 'a1', name: 'The Beatles', externalUri: '')],
    images: [],
    releaseDate: '1969',
    externalUri: '',
    totalTracks: 17,
    albumType: AlbumType.album,
  );

  final testTrack = Track(
    id: 't1',
    name: 'Come Together',
    externalUri: '',
    artists: testAlbum.artists,
    album: testAlbum,
    durationMs: 259000,
  );

  setUp(() async {
    await sl.reset();
    registerTestErrorPresentation();

    mockEngine = MockPluginEngine();
    mockMetadata = MockMetadataPlugin();
    mockAlbum = MockAlbumService();
    mockPlayerCubit = MockPlayerCubit();

    when(() => mockPlayerCubit.state).thenReturn(const PlayerState());
    when(() => mockPlayerCubit.stream).thenAnswer((_) => const Stream.empty());
    when(
      () => mockPlayerCubit.playQueue(
        any(),
        index: any(named: 'index'),
        pending: any(named: 'pending'),
      ),
    ).thenAnswer((_) async {});

    sl.registerLazySingleton<MetadataPluginEngine>(() => mockEngine);
    sl.registerLazySingleton<NoticeBus>(() => NoticeBus());
  sl.registerLazySingleton<MediaRepository>(() => MediaRepository(mockEngine));

    when(() => mockEngine.hasMetadata).thenReturn(true);
    when(() => mockEngine.metadata).thenReturn(mockMetadata);
    when(() => mockMetadata.album).thenReturn(mockAlbum);

    final mockAuth = MockAuthService();
    when(() => mockMetadata.auth).thenReturn(mockAuth);
    when(() => mockAuth.isAuthenticated()).thenAnswer((_) async => false);
    sl.registerLazySingleton<UserCubit>(() => TestUserCubit(testUserState()));
  });

  Widget buildTestableWidget() {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MultiBlocProvider(
        providers: [
          BlocProvider<PlayerCubit>.value(value: mockPlayerCubit),
          BlocProvider<UserCubit>.value(value: sl<UserCubit>()),
        ],
        child: AlbumPage(album: testAlbum),
      ),
    );
  }

  void stubAlbumSections() {
    when(() => mockAlbum.getAlbum('al1')).thenAnswer((_) async => testAlbum);
    when(() => mockAlbum.tracks('al1', offset: 0, limit: 20)).thenAnswer(
      (_) async => PaginatedResult<Track>(
        items: [testTrack],
        total: 17,
        offset: 0,
        limit: 20,
      ),
    );
  }

  group('AlbumPage Widget Tests', () {
    testWidgets('renders album header and track list', (tester) async {
      when(() => mockAlbum.getAlbum('al1')).thenAnswer((_) async => testAlbum);
      when(() => mockAlbum.tracks('al1', offset: 0, limit: 20)).thenAnswer(
        (_) async => PaginatedResult<Track>(
          items: [testTrack],
          total: 17,
          offset: 0,
          limit: 20,
        ),
      );

      await tester.pumpWidget(buildTestableWidget());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Abbey Road'), findsNWidgets(2)); // Header + AppBar
      expect(
        find.text('The Beatles'),
        findsNWidgets(2),
      ); // Header Subtitle + Track Tile Subtitle
      expect(find.text('Come Together'), findsOneWidget);
    });

    testWidgets('hides the heart while the saved index is unknown',
        (tester) async {
      stubAlbumSections();

      await tester.pumpWidget(buildTestableWidget());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byIcon(Icons.favorite_rounded), findsNothing);
      expect(find.byIcon(Icons.favorite_border_rounded), findsNothing);
      expect(
        (sl<UserCubit>() as TestUserCubit).refreshed,
        [MediaItemType.album],
      );
    });

    testWidgets('shows the heart without reloading when the index is known',
        (tester) async {
      stubAlbumSections();
      (sl<UserCubit>() as TestUserCubit).set(
        testUserState(loaded: {MediaItemType.album}),
      );

      await tester.pumpWidget(buildTestableWidget());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
      expect((sl<UserCubit>() as TestUserCubit).refreshed, isEmpty);
    });

    testWidgets('shows a full heart for a saved album', (tester) async {
      stubAlbumSections();
      (sl<UserCubit>() as TestUserCubit).set(
        testUserState(
          loaded: {MediaItemType.album},
          albumIds: {'al1'},
        ),
      );

      await tester.pumpWidget(buildTestableWidget());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border_rounded), findsNothing);
    });

    testWidgets('play all starts the album with the pending source', (
      tester,
    ) async {
      registerFallbackValue(<Track>[]);
      stubAlbumSections();

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump();

      final captured = verify(
        () => mockPlayerCubit.playQueue(
          captureAny(),
          index: 0,
          pending: captureAny(named: 'pending'),
        ),
      ).captured;

      expect(captured[0], [testTrack]);
      expect(captured[1], isA<PendingSource>());
      expect((captured[1] as PendingSource).nextOffset, 1);
    });

    testWidgets('shuffle starts at once with the loaded tracks and pending', (
      tester,
    ) async {
      registerFallbackValue(<Track>[]);
      when(() => mockAlbum.getAlbum('al1')).thenAnswer((_) async => testAlbum);
      when(() => mockAlbum.tracks('al1', offset: 0, limit: 20)).thenAnswer(
        (_) async => PaginatedResult(
          items: [testTrack],
          total: 2,
          offset: 0,
          limit: 20,
        ),
      );

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.shuffle_rounded));
      await tester.pumpAndSettle();

      final captured = verify(
        () => mockPlayerCubit.playQueue(
          captureAny(),
          index: 0,
          pending: captureAny(named: 'pending'),
        ),
      ).captured;

      expect(captured[0], [testTrack]);
      expect(captured[1], isA<PendingSource>());
      expect((captured[1] as PendingSource).nextOffset, 1);
      verify(() => mockPlayerCubit.toggleShuffle()).called(1);
    });

    testWidgets('shows the collection actions in the loading skeleton', (
      tester,
    ) async {
      final tracks = Completer<PaginatedResult<Track>>();
      when(() => mockAlbum.getAlbum('al1')).thenAnswer((_) async => testAlbum);
      when(
        () => mockAlbum.tracks('al1', offset: 0, limit: 20),
      ).thenAnswer((_) => tracks.future);

      await tester.pumpWidget(buildTestableWidget());
      await tester.pump();

      expect(find.byType(SkeletonTrackListHeader), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SkeletonTrackListHeader),
          matching: find.byWidgetPredicate(
            (widget) => widget is ShimmerBox && widget.width == 44.0,
          ),
        ),
        findsNWidgets(2),
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is ShimmerBox &&
              widget.width == 16.0 &&
              widget.height == 14.0,
        ),
        findsWidgets,
      );

      tracks.complete(
        PaginatedResult(items: [testTrack], total: 17, offset: 0, limit: 20),
      );
      await tester.pump();
    });
  });
}
