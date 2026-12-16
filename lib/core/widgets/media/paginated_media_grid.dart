import 'package:flutter/material.dart';
import 'package:music_are/core/widgets/media/media_card_metrics.dart';
import 'package:music_are/core/widgets/skeletons/shimmer_box.dart';

/// Paginated grid of cell widgets.
class PaginatedMediaGrid extends StatelessWidget {
  final List<Widget> children;
  final bool hasMore;
  final bool isLoadingMore;
  final VoidCallback? onLoadMore;
  final EdgeInsetsGeometry padding;

  const PaginatedMediaGrid({
    super.key,
    required this.children,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.onLoadMore,
    this.padding = const EdgeInsets.all(MediaCardMetrics.edgeInset),
  });

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (scrollInfo) {
        if (hasMore && !isLoadingMore && scrollInfo.metrics.extentAfter < 200) {
          onLoadMore?.call();
        }
        return false;
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textBlockHeight = MediaCardMetrics.textBlockHeight(context);
          final delegate = MediaCardMetrics.gridDelegate(
            maxWidth: constraints.maxWidth,
            textBlockHeight: textBlockHeight,
          );
          final columns = delegate.crossAxisCount;
          final cellWidth = MediaCardMetrics.gridCellWidth(
            constraints.maxWidth,
            columns,
          );
          final cellHeight = cellWidth + textBlockHeight;
          final loadedCells = children.length;
          final remainder = loadedCells % columns;
          final skeletonCount = isLoadingMore
              ? (remainder == 0 ? columns : columns - remainder)
              : 0;

          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: padding,
            gridDelegate: delegate,
            itemCount: children.length + skeletonCount,
            itemBuilder: (context, index) {
              if (index < children.length) return children[index];
              return ShimmerBox(
                width: cellWidth,
                height: cellHeight,
                borderRadius: BorderRadius.circular(MediaCardMetrics.radius),
              );
            },
          );
        },
      ),
    );
  }
}
