import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_are/core/widgets/skeletons/shimmer_box.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_track_list.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_track_list_header.dart';

void main() {
  group('SkeletonTrackList trailing flags', () {
    Future<void> pumpList(
      WidgetTester tester,
      SkeletonTrackList list,
    ) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: list)));
      await tester.pump();
    }

    testWidgets('shows duration and options by default', (tester) async {
      await pumpList(tester, const SkeletonTrackList(count: 1));

      expect(find.byType(ShimmerBox), findsNWidgets(5));
    });

    testWidgets('hides only the duration shimmer', (tester) async {
      await pumpList(
        tester,
        const SkeletonTrackList(count: 1, showDuration: false),
      );

      expect(find.byType(ShimmerBox), findsNWidgets(4));
    });

    testWidgets('hides both trailing shimmers', (tester) async {
      await pumpList(
        tester,
        const SkeletonTrackList(
          count: 1,
          showDuration: false,
          showOptions: false,
        ),
      );

      expect(find.byType(ShimmerBox), findsNWidgets(3));
    });
  });

  group('SkeletonTrackListHeader', () {
    Finder circles() => find.byWidgetPredicate(
      (widget) =>
          widget is ShimmerBox &&
          widget.width == 44.0 &&
          widget.height == 44.0 &&
          widget.borderRadius ==
              const BorderRadius.all(Radius.circular(22.0)),
    );

    testWidgets('centers the action placeholders when there is no title', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SkeletonTrackListHeader())),
      );
      await tester.pump();

      expect(circles(), findsNWidgets(2));
      final playRect = tester.getRect(circles().at(0));
      final shuffleRect = tester.getRect(circles().at(1));
      final width = tester.getSize(find.byType(Scaffold)).width;

      expect((playRect.left + shuffleRect.right) / 2, closeTo(width / 2, 1.0));
    });

    testWidgets('keeps title and actions in the loaded layout', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SkeletonTrackListHeader(showTitle: true)),
        ),
      );
      await tester.pump();

      final titleRect = tester.getRect(
        find.byWidgetPredicate(
          (widget) => widget is ShimmerBox && widget.width == 200.0,
        ),
      );
      final width = tester.getSize(find.byType(Scaffold)).width;

      expect(circles(), findsNWidgets(2));
      expect(titleRect.left, 16.0);
      expect(tester.getTopRight(circles().at(1)).dx, greaterThan(width * 0.75));
    });

    testWidgets('renders nothing without a title or actions', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SkeletonTrackListHeader(showActions: false),
          ),
        ),
      );

      expect(find.byType(ShimmerBox), findsNothing);
    });

    testWidgets('reserves the track number for album-like lists', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SkeletonTrackList(count: 1, showIndex: true),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is ShimmerBox &&
              widget.width == 16.0 &&
              widget.height == 14.0,
        ),
        findsOneWidget,
      );
    });

    testWidgets('SkeletonTrackList renders the actions when asked', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SkeletonTrackList(count: 1, showActions: true),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(SkeletonTrackListHeader), findsOneWidget);
      expect(circles(), findsNWidgets(2));
    });
  });
}
