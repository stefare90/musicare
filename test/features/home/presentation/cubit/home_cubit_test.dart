import 'package:flutter_test/flutter_test.dart';
import 'package:musicare_host_sdk/metadata.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/features/plugin/metadata/data/repositories/browse_repository.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/core/models/section_state.dart';
import 'package:music_are/features/home/presentation/cubit/home_cubit.dart';
import 'package:music_are/features/home/presentation/cubit/home_state.dart';
import 'package:music_are/features/plugin/metadata/data/services/metadata_plugin_engine.dart';
import 'package:music_are/features/plugin/shared/data/exceptions/plugin_exceptions.dart';

import '../../../../helpers/error_presentation_test_helpers.dart';

class MockPluginEngine extends Mock implements MetadataPluginEngine {}

class MetadataPlugin {}

class MockMetadataPlugin extends Mock implements IMetadataPlugin {}

class MockBrowseService extends Mock implements IBrowse {}

void main() {
  group('HomeCubit Unit Tests', () {
    late MockPluginEngine mockEngine;
    late MockMetadataPlugin mockMetadata;
    late MockBrowseService mockBrowse;
    late NoticeBus noticeBus;
    late AppLog log;
    late HomeCubit cubit;

    final testSection = const Section(
      id: 's1',
      title: 'Top Charts',
      description: 'Popular now',
    );
    final testAlbum = Album(
      id: 'al1',
      name: 'Album 1',
      artists: [],
      releaseDate: '',
      externalUri: '',
      totalTracks: 10,
      albumType: AlbumType.album,
    );

    setUp(() {
      registerTestErrorPresentation();
      mockEngine = MockPluginEngine();
      mockMetadata = MockMetadataPlugin();
      mockBrowse = MockBrowseService();
      noticeBus = NoticeBus();
      log = AppLog.instance;
      log.clear();
      cubit = HomeCubit(BrowseRepository(mockEngine), noticeBus);
    });

    tearDown(() {
      cubit.close();
    });

    test('initial state has default skeleton sections', () {
      expect(cubit.state.sections.length, equals(3));
      expect(cubit.state.isLoading, isTrue);
    });

    test(
      'fetchSections sets error section when plugin is not loaded',
      () async {
        when(() => mockEngine.hasMetadata).thenReturn(false);

        expectLater(
          cubit.stream,
          emitsInOrder([
            isA<HomeState>()
                .having((s) => s.hasError, 'hasError', isTrue)
                .having(
                  (s) => s.error,
                  'error',
                  isA<PluginNotLoadedException>(),
                ),
          ]),
        );

        await cubit.fetchSections();

        final entry = log.snapshot().single;
        expect(entry.area, AppLogArea.metadata);
        expect(entry.level, AppLogLevel.warn);
      },
    );

    test(
      'fetchSections populates browse sections and items on success',
      () async {
        when(() => mockEngine.hasMetadata).thenReturn(true);
        when(() => mockEngine.metadata).thenReturn(mockMetadata);
        when(() => mockMetadata.browse).thenReturn(mockBrowse);

        when(() => mockBrowse.sections(offset: 0, limit: 10)).thenAnswer(
          (_) async => PaginatedResult<Section>(
            items: [testSection],
            total: 1,
            offset: 0,
            limit: 10,
          ),
        );

        when(
          () => mockBrowse.sectionItems('s1', offset: 0, limit: 10),
        ).thenAnswer(
          (_) async => PaginatedResult<MediaItem>(
            items: [testAlbum],
            total: 1,
            offset: 0,
            limit: 10,
          ),
        );

        expectLater(
          cubit.stream,
          emitsInOrder([
            isA<HomeState>().having(
              (s) => s.sections.length,
              'sections length',
              1,
            ),
            isA<HomeState>()
                .having(
                  (s) => s.sections.first.itemsState.data.length,
                  'items length',
                  1,
                )
                .having(
                  (s) => s.sections.first.section.title,
                  'section title',
                  'Top Charts',
                ),
          ]),
        );

        await cubit.fetchSections();
      },
    );
    test(
      'retrySection sets section state to loading and re-fetches items',
      () async {
        when(() => mockEngine.hasMetadata).thenReturn(true);
        when(() => mockEngine.metadata).thenReturn(mockMetadata);
        when(() => mockMetadata.browse).thenReturn(mockBrowse);

        when(
          () => mockBrowse.sectionItems('s1', offset: 0, limit: 10),
        ).thenAnswer(
          (_) async => PaginatedResult<MediaItem>(
            items: [testAlbum],
            total: 1,
            offset: 0,
            limit: 10,
          ),
        );

        cubit.emit(
          HomeState(
            sections: [
              SectionWithItems(
                section: testSection,
                itemsState: SectionState.error(Exception('Failed'), const []),
              ),
            ],
          ),
        );

        await cubit.retrySection('s1');
        await Future.delayed(const Duration(milliseconds: 30));

        expect(cubit.state.sections.first.itemsState.data.length, equals(1));
        expect(cubit.state.sections.first.itemsState.hasError, isFalse);
      },
    );

    test('a section auth error emits a notice', () async {
      when(() => mockEngine.hasMetadata).thenReturn(true);
      when(() => mockEngine.metadata).thenReturn(mockMetadata);
      when(() => mockMetadata.browse).thenReturn(mockBrowse);
      when(() => mockBrowse.sections(offset: 0, limit: 10)).thenAnswer(
        (_) async => PaginatedResult<Section>(
          items: [testSection],
          total: 1,
          offset: 0,
          limit: 10,
        ),
      );
      final error = const MetadataAuthRequiredException('sign in');
      when(
        () => mockBrowse.sectionItems('s1', offset: 0, limit: 10),
      ).thenAnswer((_) async => throw error);

      final notices = <Object>[];
      final subscription = noticeBus.notices.listen(notices.add);
      await cubit.fetchSections();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(notices, hasLength(1));
      expect((notices.single as ErrorNotice).error, same(error));
      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.error);
      expect(entry.message, 'Home section items failed (s1)');
      expect(entry.error, contains('sign in'));
      await subscription.cancel();
    });

    test('a failed sections fetch is logged', () async {
      when(() => mockEngine.hasMetadata).thenReturn(true);
      when(() => mockEngine.metadata).thenReturn(mockMetadata);
      when(() => mockMetadata.browse).thenReturn(mockBrowse);
      when(
        () => mockBrowse.sections(offset: 0, limit: 10),
      ).thenAnswer((_) async => throw Exception('offline'));

      await cubit.fetchSections();

      final entry = log.snapshot().single;
      expect(entry.level, AppLogLevel.error);
      expect(entry.message, 'Home sections failed');
      expect(entry.stack, isNotNull);
    });
  });
}
