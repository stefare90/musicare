import 'package:flutter/material.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_track_list_header.dart';
import 'package:music_are/core/widgets/skeletons/skeleton_track_matrix_column.dart';

class SkeletonTrackMatrix extends StatelessWidget {
  final bool showTitle;
  final bool showActions;
  final int rowsCount;
  final int columnCount;
  final double totalHeight;
  final double columnWidth;

  const SkeletonTrackMatrix({
    super.key,
    this.showTitle = true,
    this.showActions = false,
    this.columnCount = 2,
    required this.rowsCount,
    required this.totalHeight,
    required this.columnWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle || showActions)
          SkeletonTrackListHeader(
            showTitle: showTitle,
            showActions: showActions,
          ),
        SizedBox(
          height: totalHeight,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            itemCount: columnCount,
            itemBuilder: (context, index) {
              return SkeletonTrackMatrixColumn(
                rowsCount: rowsCount,
                totalHeight: totalHeight,
                columnWidth: columnWidth,
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
