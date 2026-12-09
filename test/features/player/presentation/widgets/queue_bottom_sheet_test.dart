import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicare_host_sdk/metadata.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/widgets/bottom_sheets/queue_bottom_sheet.dart';
import 'package:music_are/features/player/presentation/cubit/player_cubit.dart';
import 'package:music_are/features/player/presentation/cubit/player_state.dart';
import 'package:music_are/features/player/presentation/cubit/pending_state.dart';
import 'package:music_are/features/player/presentation/cubit/queue_state.dart';
import 'package:music_are/features/plugin/shared/data/exceptions/plugin_exceptions.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_track_list.dart';

import '../../../../helpers/error_presentation_test_helpers.dart';

class MockPlayerCubit extends Mock implements PlayerCubit {}

Track createTestTrack(String id, String name) {
  return Track(
    id: id,
    name: name,
    externalUri: '',
    artists: [Artist(id: 'a1', name: 'The Beatles', externalUri: '')],
    album: Album(
      id: 'al1',
      name: 'Abbey Road',
      artists: [],
      releaseDate: '',
      externalUri: '',
      totalTracks: 1,
      albumType: AlbumType.album,
    ),
    durationMs: 200000,
  );
}

void main() {
  group('QueueBottomSheet Widget Tests', () {
    late MockPlayerCubit mockPlayerCubit;
    final track1 = createTestTrack('t1', 'Come Together');
    final track2 = createTestTrack('t2', 'Something');

    setUp(() {
      registerTestErrorPresentation();
      mockPlayerCubit = MockPlayerCubit();
      when(() => mockPlayerCubit.stream).thenAnswer((_) => const Stream.empty());
      when(() => mockPlayerCubit.skipToIndex(any())).thenAnswer((_) async {});
      when(() => mockPlayerCubit.removeFromQueue(any())).thenReturn(null);
      when(() => mockPlayerCubit.reorderQueue(any(), any())).thenReturn(null);
      when(
        () => mockPlayerCubit.retryPendingLoad(),
      ).thenAnswer((_) async {});
    });

    Widget buildTestableWidget() {
      return MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<PlayerCubit>.value(
            value: mockPlayerCubit,
            child: const QueueBottomSheet(),
          ),
        ),
      );
    }

    testWidgets('renders empty message when queue is empty', (tester) async {
      when(() => mockPlayerCubit.state).thenReturn(const PlayerState());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      expect(find.text('Playback Queue'), findsOneWidget);
      expect(find.byIcon(Icons.queue_music_rounded), findsOneWidget);
      expect(find.text('Queue is empty'), findsOneWidget);
    });

    testWidgets('renders list of tracks in queue and highlights current track', (
      tester,
    ) async {
      when(() => mockPlayerCubit.state).thenReturn(
        PlayerState(
          queue: QueueState(
            tracks: [track1, track2],
            currentIndex: 0,
            hasNext: true,
          ),
        ),
      );

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      expect(find.text('Playback Queue'), findsOneWidget);
      expect(find.text('(2)'), findsOneWidget);
      expect(find.text('Come Together'), findsOneWidget);
      expect(find.text('Something'), findsOneWidget);
      expect(find.byIcon(Icons.equalizer_rounded), findsOneWidget);
    });

    testWidgets('tapping track skips to index', (tester) async {
      when(() => mockPlayerCubit.state).thenReturn(
        PlayerState(
          queue: QueueState(
            tracks: [track1, track2],
            currentIndex: 0,
            hasNext: true,
          ),
        ),
      );

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Something'));
      await tester.pumpAndSettle();

      verify(() => mockPlayerCubit.skipToIndex(1)).called(1);
    });

    PlayerState queueStateWithPending(PendingState pending) {
      return PlayerState(
        queue: QueueState(
          tracks: [track1, track2],
          currentIndex: 0,
          hasNext: true,
        ),
        pending: pending,
      );
    }

    testWidgets('hides the pending footer when nothing is loading', (
      tester,
    ) async {
      when(() => mockPlayerCubit.state).thenReturn(
        PlayerState(
          queue: QueueState(
            tracks: [track1, track2],
            currentIndex: 0,
            hasNext: true,
          ),
        ),
      );

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      expect(find.byType(SkeletonTrackList), findsNothing);
      expect(find.text('Retry'), findsNothing);
      expect(find.text('Come Together'), findsOneWidget);
    });

    testWidgets('shows a skeleton row at the end while loading', (
      tester,
    ) async {
      when(() => mockPlayerCubit.state).thenReturn(
        queueStateWithPending(
          const PendingState(remaining: 80, isLoading: true),
        ),
      );

      await tester.pumpWidget(buildTestableWidget());
      await tester.pump();

      expect(find.byType(SkeletonTrackList), findsOneWidget);
      expect(find.text('Come Together'), findsOneWidget);
      expect(find.text('Something'), findsOneWidget);
      final footerPadding = tester.widget<Padding>(
        find.byKey(const ValueKey('queue_pending_loading')),
      );
      expect(
        footerPadding.padding,
        equals(const EdgeInsets.only(top: 4.0, bottom: 12.0)),
      );
    });

    testWidgets('shows no footer when idle with remaining', (tester) async {
      when(() => mockPlayerCubit.state).thenReturn(
        queueStateWithPending(const PendingState(remaining: 80)),
      );

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      expect(find.byType(SkeletonTrackList), findsNothing);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('shows retry on pending error and retries on tap', (
      tester,
    ) async {
      when(() => mockPlayerCubit.state).thenReturn(
        queueStateWithPending(
          PendingState(error: PendingLoadException(Exception('down'))),
        ),
      );

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      verify(() => mockPlayerCubit.retryPendingLoad()).called(1);
    });
  });
}
