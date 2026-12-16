import 'package:flutter/material.dart';
import 'package:music_are/core/widgets/skeletons/shimmer_box.dart';

class SkeletonLyrics extends StatelessWidget {
  const SkeletonLyrics({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.only(top: constraints.maxHeight / 2),
          child: const SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ShimmerBox(width: 230.0, height: 24.0),
                SizedBox(height: 6.0),
                ShimmerBox(width: 130.0, height: 14.0),
                SizedBox(height: 18.0),
                ShimmerBox(width: 180.0, height: 18.0),
                SizedBox(height: 6.0),
                ShimmerBox(width: 110.0, height: 14.0),
                SizedBox(height: 18.0),
                ShimmerBox(width: 210.0, height: 18.0),
                SizedBox(height: 6.0),
                ShimmerBox(width: 140.0, height: 14.0),
                SizedBox(height: 18.0),
                ShimmerBox(width: 160.0, height: 18.0),
                SizedBox(height: 6.0),
                ShimmerBox(width: 120.0, height: 14.0),
                SizedBox(height: 18.0),
                ShimmerBox(width: 220.0, height: 18.0),
                SizedBox(height: 6.0),
                ShimmerBox(width: 150.0, height: 14.0),
                SizedBox(height: 18.0),
                ShimmerBox(width: 170.0, height: 18.0),
                SizedBox(height: 6.0),
                ShimmerBox(width: 100.0, height: 14.0),
                SizedBox(height: 18.0),
                ShimmerBox(width: 200.0, height: 18.0),
                SizedBox(height: 6.0),
                ShimmerBox(width: 130.0, height: 14.0),
                SizedBox(height: 18.0),
                ShimmerBox(width: 190.0, height: 18.0),
                SizedBox(height: 6.0),
                ShimmerBox(width: 140.0, height: 14.0),
                SizedBox(height: 18.0),
                ShimmerBox(width: 210.0, height: 18.0),
                SizedBox(height: 6.0),
                ShimmerBox(width: 120.0, height: 14.0),
              ],
            ),
          ),
        );
      },
    );
  }
}
