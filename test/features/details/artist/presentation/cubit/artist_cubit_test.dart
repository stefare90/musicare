import 'package:flutter_test/flutter_test.dart';
import 'package:musicare_host_sdk/metadata.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/features/plugin/metadata/data/repositories/media_repository.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/features/details/artist/presentation/cubit/artist_cubit.dart';
import 'package:music_are/features/plugin/metadata/data/services/metadata_plugin_engine.dart';
import 'package:music_are/features/plugin/shared/data/exceptions/plugin_exceptions.dart';

import '../../../../../helpers/error_presentation_test_helpers.dart';

class MockPluginEngine extends Mock implements MetadataPluginEngine {}

class MockMetadataPlugin extends Mock implements IMetadataPlugin {}

class MockArtistService extends Mock implements IArtist {}

void main() {
  group('ArtistCubit Unit Tests', () {
    late MockPluginEngine mockPluginEngine;
    late MockMetadataPlugin mockMetadataPlugin;
    late MockArtistService mockArtistService;
    late NoticeBus noticeBus;
    late AppLog log;
    late ArtistCubit cubit;

    final initialArtist = Artist(
      id: 'a1',
      name: 'The Beatles',
      externalUri: '',
    );

    final fullArtist = Artist(
      id: 'a1',
      name: 'The Beatles',
      externalUri: '',
      genres: ['Rock', 'Pop'],
    );

    Track createTrack(String id, String name) {
      return Track(
        id: id,
        name: name,
        externalUri: '',
        artists: [initialArtist],
        album: Album(
          id: 'al1',
          name: 'Single',
          artists: [],
          releaseDate: '',
          externalUri: '',
          totalTracks: 1,
          albumType: AlbumType.single,
        ),
        durationMs: 431000,
      );
    }

    final testAlbum = Album(
      id: 'al1',
      name: 'Abbey Road',
      artists: [initialArtist],
      releaseDate: '1969',
      externalUri: '',
      totalTracks: 17,
      albumType: AlbumType.album,
    );

    setUp(() {
      registerTestErrorPresentation();
      mockPluginEngine = MockPluginEngine();
      mockMetadataPlugin = MockMetadataPlugin();
      mockArtistService = MockArtistService();

      noticeBus = NoticeBus();
      log = AppLog.instance;
      log.clear();
      cubit = ArtistCubit(
        MediaRepository(mockPluginEngine),
        noticeBus,
        initialArtist,
      );
    });

    tearDown(() {
      cubit.close();
    });

    test('initial state holds initial artist', () {
      expect(cubit.state.artist, equals(initialArtist));
    });

    test(
      'loadArtist sets error on all sections if metadata plugin is missing',
      () async {
        when(() => mockPluginEngine.hasMetadata).thenReturn(false);

        await cubit.loadArtist();

        expect(cubit.state.isTotalFailure, isTrue);
        expect(cubit.state.firstError, isNotNull);
        final entry = log.snapshot().single;
        expect(entry.area, AppLogArea.metadata);
        expect(entry.level, AppLogLevel.warn);
        expect(entry.message, contains('a1'));
      },
    );

    test(
      'loadArtist fetches full artist, top tracks (limit 6), albums and related artists',
      () async {
        when(() => mockPluginEngine.hasMetadata).thenReturn(true);
        when(() => mockPluginEngine.metadata).thenReturn(mockMetadataPlugin);
        when(() => mockMetadataPlugin.artist).thenReturn(mockArtistService);

        when(
          () => mockArtistService.getArtist('a1'),
        ).thenAnswer((_) async => fullArtist);

        when(
          () => mockArtistService.topTracks('a1', offset: 0, limit: 6),
        ).thenAnswer(
          (_) async => PaginatedResult(
            items: [createTrack('t1', 'Hey Jude')],
            total: 10,
            offset: 0,
            limit: 6,
          ),
        );

        when(
          () => mockArtistService.albums('a1', offset: 0, limit: 6),
        ).thenAnswer(
          (_) async => PaginatedResult(
            items: [testAlbum],
            total: 1,
            offset: 0,
            limit: 6,
          ),
        );

        when(
          () => mockArtistService.related('a1', offset: 0, limit: 6),
        ).thenAnswer(
          (_) async => PaginatedResult(
            items: [initialArtist],
            total: 1,
            offset: 0,
            limit: 6,
          ),
        );

        await cubit.loadArtist();
        await Future.delayed(const Duration(milliseconds: 50));

        expect(cubit.state.artist.genres, contains('Rock'));
        expect(cubit.state.topTracks.data.items.length, equals(1));
        expect(cubit.state.albums.data.items.length, equals(1));
        expect(cubit.state.related.data.items.length, equals(1));
        expect(cubit.state.hasAnyDataLoaded, isTrue);
      },
    );

    test('fetchMoreTopTracks appends next chunk of tracks', () async {
      when(() => mockPluginEngine.hasMetadata).thenReturn(true);
      when(() => mockPluginEngine.metadata).thenReturn(mockMetadataPlugin);
      when(() => mockMetadataPlugin.artist).thenReturn(mockArtistService);

      when(
        () => mockArtistService.getArtist('a1'),
      ).thenAnswer((_) async => fullArtist);

      when(
        () => mockArtistService.topTracks('a1', offset: 0, limit: 6),
      ).thenAnswer(
        (_) async => PaginatedResult(
          items: [createTrack('t1', 'Track 1')],
          total: 2,
          offset: 0,
          limit: 6,
        ),
      );

      when(
        () => mockArtistService.albums('a1', offset: 0, limit: 6),
      ).thenAnswer((_) async => const PaginatedResult.empty());

      when(
        () => mockArtistService.related('a1', offset: 0, limit: 6),
      ).thenAnswer((_) async => const PaginatedResult.empty());

      when(
        () => mockArtistService.topTracks('a1', offset: 1, limit: 6),
      ).thenAnswer(
        (_) async => PaginatedResult(
          items: [createTrack('t2', 'Track 2')],
          total: 2,
          offset: 1,
          limit: 6,
        ),
      );

      await cubit.loadArtist();
      await Future.delayed(const Duration(milliseconds: 50));
      expect(cubit.state.topTracks.data.items.length, equals(1));

      await cubit.fetchMoreTopTracks(limit: 6);
      expect(cubit.state.topTracks.data.items.length, equals(2));
      expect(cubit.state.topTracks.data.items[1].name, equals('Track 2'));
    });

    group('fetchMoreRelated', () {
      Artist relatedArtist(String id) =>
          Artist(id: id, name: 'Artist $id', externalUri: '');

      Future<void> loadFirstPage({
        required List<Artist> items,
        required int total,
      }) async {
        when(() => mockPluginEngine.hasMetadata).thenReturn(true);
        when(() => mockPluginEngine.metadata).thenReturn(mockMetadataPlugin);
        when(() => mockMetadataPlugin.artist).thenReturn(mockArtistService);
        when(
          () => mockArtistService.getArtist('a1'),
        ).thenAnswer((_) async => fullArtist);
        when(
          () => mockArtistService.topTracks('a1', offset: 0, limit: 6),
        ).thenAnswer((_) async => const PaginatedResult.empty());
        when(
          () => mockArtistService.albums('a1', offset: 0, limit: 6),
        ).thenAnswer((_) async => const PaginatedResult.empty());
        when(
          () => mockArtistService.related('a1', offset: 0, limit: 6),
        ).thenAnswer(
          (_) async => PaginatedResult(
            items: items,
            total: total,
            offset: 0,
            limit: 6,
          ),
        );

        await cubit.loadArtist();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }

      test('advances the offset over candidates, not over resolved items', () async {
        // 18 candidates, 6 per page, two per page unresolvable: every page
        // resolves 4 profiles, so items.length would ask 4 and then 8.
        await loadFirstPage(
          items: ['r1', 'r2', 'r3', 'r4'].map(relatedArtist).toList(),
          total: 18,
        );
        when(() => mockArtistService.related('a1', offset: 6, limit: 6)).thenAnswer(
          (_) async => PaginatedResult(
            items: ['r4', 'r5', 'r6', 'r7'].map(relatedArtist).toList(),
            total: 18,
            offset: 6,
            limit: 6,
          ),
        );
        when(
          () => mockArtistService.related('a1', offset: 12, limit: 6),
        ).thenAnswer(
          (_) async => PaginatedResult(
            items: ['r8', 'r9', 'r10', 'r11'].map(relatedArtist).toList(),
            total: 18,
            offset: 12,
            limit: 6,
          ),
        );

        await cubit.fetchMoreRelated(limit: 6);

        expect(
          cubit.state.related.data.items.map((a) => a.id),
          ['r1', 'r2', 'r3', 'r4', 'r5', 'r6', 'r7'],
        );
        expect(cubit.state.related.data.offset, 6);
        expect(cubit.state.related.data.limit, 6);

        await cubit.fetchMoreRelated(limit: 6);

        final ids = cubit.state.related.data.items.map((a) => a.id).toList();
        expect(ids, hasLength(11));
        expect(ids.toSet(), hasLength(ids.length));
        expect(ids.first, 'r1');
        expect(ids.last, 'r11');
        verify(
          () => mockArtistService.related('a1', offset: 6, limit: 6),
        ).called(1);
        verify(
          () => mockArtistService.related('a1', offset: 12, limit: 6),
        ).called(1);

        // Candidates exhausted (12 + 6 == 18) even though 11 < 18 items are shown.
        await cubit.fetchMoreRelated(limit: 6);
        verifyNever(
          () => mockArtistService.related('a1', offset: 18, limit: 6),
        );
      });

      test('stops when the candidates are covered by short pages', () async {
        await loadFirstPage(
          items: ['r1', 'r2', 'r3', 'r4'].map(relatedArtist).toList(),
          total: 10,
        );
        when(
          () => mockArtistService.related('a1', offset: 6, limit: 6),
        ).thenAnswer(
          (_) async => PaginatedResult(
            items: ['r5', 'r6'].map(relatedArtist).toList(),
            total: 10,
            offset: 6,
            limit: 6,
          ),
        );

        await cubit.fetchMoreRelated(limit: 6);
        await cubit.fetchMoreRelated(limit: 6);

        expect(cubit.state.related.data.items, hasLength(6));
        verify(
          () => mockArtistService.related('a1', offset: 6, limit: 6),
        ).called(1);
        verifyNever(
          () => mockArtistService.related('a1', offset: 12, limit: 6),
        );
      });

      test('keeps an empty related list unchanged', () async {
        await loadFirstPage(items: const [], total: 0);

        await cubit.fetchMoreRelated(limit: 6);

        expect(cubit.state.related.data.items, isEmpty);
        expect(cubit.state.related.data.total, 0);
        verifyNever(() => mockArtistService.related('a1', offset: 6, limit: 6));
      });
    });

    test('a section fetch emits a notice when it needs one', () async {
      when(() => mockPluginEngine.hasMetadata).thenReturn(true);
      when(() => mockPluginEngine.metadata).thenReturn(mockMetadataPlugin);
      when(() => mockMetadataPlugin.artist).thenReturn(mockArtistService);
      final error = const MetadataAuthRequiredException('sign in');
      when(
        () => mockArtistService.topTracks('a1', offset: 0, limit: 6),
      ).thenAnswer((_) async => throw error);

      final notices = <Object>[];
      final subscription = noticeBus.notices.listen(notices.add);
      cubit.fetchTopTracks();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(notices, hasLength(1));
      expect((notices.single as ErrorNotice).error, same(error));
      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.error);
      expect(entry.message, 'Artist top tracks failed (a1)');
      expect(entry.error, contains('sign in'));
      await subscription.cancel();
    });

    test('logs each failed section with the artist id', () async {
      when(() => mockPluginEngine.hasMetadata).thenReturn(true);
      when(() => mockPluginEngine.metadata).thenReturn(mockMetadataPlugin);
      when(() => mockMetadataPlugin.artist).thenReturn(mockArtistService);
      when(
        () => mockArtistService.topTracks('a1', offset: 0, limit: 6),
      ).thenAnswer((_) async => throw Exception('top'));
      when(
        () => mockArtistService.albums('a1', offset: 0, limit: 6),
      ).thenAnswer((_) async => throw Exception('albums'));
      when(
        () => mockArtistService.related('a1', offset: 0, limit: 6),
      ).thenAnswer((_) async => throw Exception('related'));

      cubit.fetchTopTracks();
      cubit.fetchAlbums();
      cubit.fetchRelated();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final messages = log.snapshot().map((entry) => entry.message);
      expect(messages, contains('Artist albums failed (a1)'));
      expect(messages, contains('Artist related failed (a1)'));
    });

    test('logs a failed artist detail lookup as debug', () async {
      when(() => mockPluginEngine.hasMetadata).thenReturn(true);
      when(() => mockPluginEngine.metadata).thenReturn(mockMetadataPlugin);
      when(() => mockMetadataPlugin.artist).thenReturn(mockArtistService);
      when(
        () => mockArtistService.getArtist('a1'),
      ).thenAnswer((_) async => throw Exception('details'));
      when(
        () => mockArtistService.topTracks('a1', offset: 0, limit: 6),
      ).thenAnswer((_) async => const PaginatedResult.empty());
      when(
        () => mockArtistService.albums('a1', offset: 0, limit: 6),
      ).thenAnswer((_) async => const PaginatedResult.empty());
      when(
        () => mockArtistService.related('a1', offset: 0, limit: 6),
      ).thenAnswer((_) async => const PaginatedResult.empty());

      await cubit.loadArtist();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.debug);
      expect(entry.message, 'Artist details failed (a1)');
    });

    test('logs each failed load-more with the artist id', () async {
      when(() => mockPluginEngine.hasMetadata).thenReturn(true);
      when(() => mockPluginEngine.metadata).thenReturn(mockMetadataPlugin);
      when(() => mockMetadataPlugin.artist).thenReturn(mockArtistService);
      when(
        () => mockArtistService.getArtist('a1'),
      ).thenAnswer((_) async => fullArtist);
      when(
        () => mockArtistService.topTracks('a1', offset: 0, limit: 6),
      ).thenAnswer(
        (_) async => PaginatedResult(
          items: [createTrack('t1', 'Track 1')],
          total: 2,
          offset: 0,
          limit: 6,
        ),
      );
      when(
        () => mockArtistService.albums('a1', offset: 0, limit: 6),
      ).thenAnswer(
        (_) async => PaginatedResult(
          items: [testAlbum],
          total: 2,
          offset: 0,
          limit: 6,
        ),
      );
      when(
        () => mockArtistService.related('a1', offset: 0, limit: 6),
      ).thenAnswer(
        (_) async => PaginatedResult(
          items: [initialArtist],
          total: 8,
          offset: 0,
          limit: 6,
        ),
      );
      for (final call in [
        () => mockArtistService.topTracks('a1', offset: 1, limit: 6),
        () => mockArtistService.albums('a1', offset: 1, limit: 6),
        () => mockArtistService.related('a1', offset: 6, limit: 6),
      ]) {
        when(call).thenAnswer((_) async => throw Exception('more'));
      }

      await cubit.loadArtist();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await cubit.fetchMoreTopTracks(limit: 6);
      await cubit.fetchMoreAlbums(limit: 6);
      await cubit.fetchMoreRelated(limit: 6);

      final messages = log.snapshot().map((entry) => entry.message);
      expect(messages, contains('Artist top tracks load more failed (a1)'));
      expect(messages, contains('Artist albums load more failed (a1)'));
      expect(messages, contains('Artist related load more failed (a1)'));
    });

    test('a section fetch stays silent for non-notifiable errors', () async {
      when(() => mockPluginEngine.hasMetadata).thenReturn(true);
      when(() => mockPluginEngine.metadata).thenReturn(mockMetadataPlugin);
      when(() => mockMetadataPlugin.artist).thenReturn(mockArtistService);
      when(
        () => mockArtistService.topTracks('a1', offset: 0, limit: 6),
      ).thenAnswer((_) async => throw Exception('network'));

      final notices = <Object>[];
      final subscription = noticeBus.notices.listen(notices.add);
      cubit.fetchTopTracks();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(notices, isEmpty);
      await subscription.cancel();
    });

    group('pendingTopTracksSource', () {
      test('returns null when nothing is loaded', () {
        expect(cubit.pendingTopTracksSource(), isNull);
      });

      test('returns a source bound to the loaded window', () async {
        when(() => mockPluginEngine.hasMetadata).thenReturn(true);
        when(() => mockPluginEngine.metadata).thenReturn(mockMetadataPlugin);
        when(() => mockMetadataPlugin.artist).thenReturn(mockArtistService);
        final first = createTrack('t1', 'Hey Jude');
        final second = createTrack('t2', 'Let It Be');
        when(
          () => mockArtistService.topTracks('a1', offset: 0, limit: 6),
        ).thenAnswer(
          (_) async => PaginatedResult<Track>(
            items: [first],
            total: 2,
            offset: 0,
            limit: 6,
          ),
        );
        when(
          () => mockArtistService.topTracks('a1', offset: 1, limit: 20),
        ).thenAnswer(
          (_) async => PaginatedResult<Track>(
            items: [second],
            total: 2,
            offset: 1,
            limit: 20,
          ),
        );

        cubit.fetchTopTracks();
        await Future<void>.delayed(const Duration(milliseconds: 20));

        final source = cubit.pendingTopTracksSource();
        expect(source, isNotNull);
        final pending = source!;
        expect(pending.nextOffset, equals(1));
        expect(pending.total, equals(2));

        final page = await pending.loader(pending.nextOffset);
        expect(page.items.single.id, equals('t2'));
      });

      test('returns null when the list is complete', () async {
        when(() => mockPluginEngine.hasMetadata).thenReturn(true);
        when(() => mockPluginEngine.metadata).thenReturn(mockMetadataPlugin);
        when(() => mockMetadataPlugin.artist).thenReturn(mockArtistService);
        when(
          () => mockArtistService.topTracks('a1', offset: 0, limit: 6),
        ).thenAnswer(
          (_) async => PaginatedResult<Track>(
            items: [createTrack('t1', 'Hey Jude')],
            total: 1,
            offset: 0,
            limit: 6,
          ),
        );

        cubit.fetchTopTracks();
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(cubit.pendingTopTracksSource(), isNull);
      });
    });
    group('loadAllTopTracks', () {
      Future<void> wireEngine() async {
        when(() => mockPluginEngine.hasMetadata).thenReturn(true);
        when(() => mockPluginEngine.metadata).thenReturn(mockMetadataPlugin);
        when(() => mockMetadataPlugin.artist).thenReturn(mockArtistService);
      }

      test('reads every page in order', () async {
        await wireEngine();
        when(
          () => mockArtistService.topTracks('a1', offset: 0, limit: 20),
        ).thenAnswer(
          (_) async => PaginatedResult<Track>(
            items: [createTrack('t1', 'Song 1')],
            total: 3,
            offset: 0,
            limit: 20,
          ),
        );
        when(
          () => mockArtistService.topTracks('a1', offset: 1, limit: 20),
        ).thenAnswer(
          (_) async => PaginatedResult<Track>(
            items: [createTrack('t2', 'Song 2'), createTrack('t3', 'Song 3')],
            total: 3,
            offset: 1,
            limit: 20,
          ),
        );

        final all = await cubit.loadAllTopTracks();

        expect(all?.map((t) => t.id), ['t1', 't2', 't3']);
      });

      test('rethrows a page failure without notifying', () async {
        await wireEngine();
        when(
          () => mockArtistService.topTracks('a1', offset: 0, limit: 20),
        ).thenAnswer(
          (_) async => PaginatedResult<Track>(
            items: [createTrack('t1', 'Song 1')],
            total: 2,
            offset: 0,
            limit: 20,
          ),
        );
        when(
          () => mockArtistService.topTracks('a1', offset: 1, limit: 20),
        ).thenThrow(const PendingLoadException('boom'));

        final notices = <Object>[];
        final subscription = noticeBus.notices.listen(notices.add);
        Object? caught;
        try {
          await cubit.loadAllTopTracks();
        } catch (e) {
          caught = e;
        }
        await Future<void>.delayed(Duration.zero);
        await subscription.cancel();

        expect(caught, isA<PendingLoadException>());
        expect(notices, isEmpty);
      });
    });
  });
}
