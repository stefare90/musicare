import 'package:flutter/material.dart';
import 'package:music_are/core/models/media_type.dart';
import 'package:music_are/core/theme/theme_extension.dart';
import 'package:music_are/core/widgets/media/media_cover_image.dart';
import 'package:musicare_host_sdk/metadata.dart' show Track;

class LyricsTrackPill extends StatelessWidget {
  final Track track;

  const LyricsTrackPill({super.key, required this.track});

  @override
  Widget build(BuildContext context) {
    final artistNames = track.artists.map((artist) => artist.name).join(', ');

    return Container(
      height: 56.0,
      padding: const EdgeInsets.symmetric(horizontal: 18.0),
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(
                color: context.colorScheme.onSurface.withValues(alpha: 0.2),
              ),
            ),
            child: MediaCoverImage(
              images: track.album.images,
              mediaType: MediaType.track,
              width: 40,
              height: 40,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 10.0),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  track.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleSmall,
                ),
                if (artistNames.isNotEmpty)
                  Text(
                    artistNames,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.labelSmall,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
