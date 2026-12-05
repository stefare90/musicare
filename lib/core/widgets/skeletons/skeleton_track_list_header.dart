import 'package:flutter/material.dart';
import 'package:music_are/core/widgets/skeletons/shimmer_box.dart';

class SkeletonTrackListHeader extends StatelessWidget {
  static const double _buttonSize = 44.0;
  static const double _buttonGap = 8.0;

  final bool showTitle;
  final bool showActions;

  const SkeletonTrackListHeader({
    super.key,
    this.showTitle = false,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!showTitle && !showActions) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: showTitle
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          if (showTitle)
            const Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: ShimmerBox(width: 200.0, height: 20.0),
              ),
            ),
          if (showTitle && showActions) const SizedBox(width: _buttonGap),
          if (showActions) ...[
            const ShimmerBox(
              width: _buttonSize,
              height: _buttonSize,
              borderRadius: BorderRadius.all(
                Radius.circular(_buttonSize / 2),
              ),
            ),
            const SizedBox(width: _buttonGap),
            const ShimmerBox(
              width: _buttonSize,
              height: _buttonSize,
              borderRadius: BorderRadius.all(
                Radius.circular(_buttonSize / 2),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
