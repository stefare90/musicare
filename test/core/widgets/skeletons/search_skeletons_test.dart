import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicare_host_sdk/metadata.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/widgets/media/media_card.dart';
import 'package:music_are/core/widgets/media/media_card_metrics.dart';
import 'package:music_are/core/widgets/media/section_row.dart';
import 'package:music_are/core/widgets/skeletons/shimmer_box.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_media_grid.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_search_all.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_section_row.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_track_matrix.dart';

void main() {
  group('Search Skeletons Tests', () {
    testWidgets(
      'SkeletonMediaGrid pads its placeholders to whole rows',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SkeletonMediaGrid(itemCount: 6),
            ),
          ),
        );

        expect(find.byType(GridView), findsOneWidget);
        final columns = MediaCardMetrics.gridColumns(800);
        expect(
          find.byType(ShimmerBox),
          findsNWidgets(MediaCardMetrics.pageSizeForColumns(6, columns)),
        );
      },
    );

    testWidgets('SkeletonSearchAll renders the track matrix plus one section '
        'row per non-track All section', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 2000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SkeletonSearchAll(),
          ),
        ),
      );

      expect(find.byType(SkeletonTrackMatrix), findsOneWidget);
      expect(find.byType(SkeletonSectionRow), findsNWidgets(3));
      expect(find.byType(ListView), findsWidgets);
    });

    testWidgets('SkeletonSectionRow cards match the real MediaCard footprint', (
      tester,
    ) async {
      final album = Album(
        id: 'al1',
        name: 'Abbey Road',
        artists: const [],
        releaseDate: '1969',
        externalUri: '',
        totalTracks: 17,
        albumType: AlbumType.album,
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SectionRow(title: 'Albums', items: [album]),
          ),
        ),
      );
      final realSize = tester.getSize(find.byType(MediaCard).first);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SkeletonSectionRow()),
        ),
      );
      final skeletonCard = tester
          .widgetList<ShimmerBox>(find.byType(ShimmerBox))
          .firstWhere(
            (box) => box.width == MediaCardMetrics.rowCardWidth,
          );

      expect(skeletonCard.width, realSize.width);
      expect(skeletonCard.height, realSize.height);
    });

    testWidgets('SkeletonSectionRow reserves the description and shadow inset', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SkeletonSectionRow(showDescription: true)),
        ),
      );

      final context = tester.element(find.byType(SkeletonSectionRow));
      final description = tester.widget<ShimmerBox>(
        find.byWidgetPredicate(
          (widget) => widget is ShimmerBox && widget.width == 160.0,
        ),
      );
      final rowSize = tester.getSize(find.byType(ListView));

      expect(
        description.height,
        closeTo(MediaCardMetrics.sectionDescriptionHeight(context), 0.01),
      );
      expect(
        rowSize.height,
        closeTo(
          MediaCardMetrics.rowHeight(context) +
              MediaCardMetrics.cardShadowInset,
          0.01,
        ),
      );
    });

    testWidgets('SkeletonMediaGrid cell matches MediaCardMetrics cell', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SkeletonMediaGrid(itemCount: 4)),
        ),
      );

      final firstBox = tester.widget<ShimmerBox>(find.byType(ShimmerBox).first);
      // Default test viewport is 800x600 logical pixels.
      final columns = MediaCardMetrics.gridColumns(800);
      final cell = MediaCardMetrics.gridCellWidth(800, columns);

      expect(firstBox.width, closeTo(cell, 0.01));
      expect(firstBox.height, greaterThan(cell));
    });
  });
}

