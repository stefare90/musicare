import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:musicare_host_sdk/metadata.dart' as sdk;
import 'package:music_are/core/models/media_type.dart';
import 'package:music_are/core/theme/theme_extension.dart';
import 'package:music_are/core/widgets/media/icon_cover.dart';
import 'package:music_are/core/widgets/skeletons/shimmer_box.dart';

class MediaCoverImage extends StatelessWidget {
  final List<sdk.Image>? images;
  final MediaType mediaType;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxFit fit;
  final bool showLoadingPlaceholder;
  final IconData? fallbackIcon;

  const MediaCoverImage({
    super.key,
    this.images,
    required this.mediaType,
    this.width,
    this.height,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.showLoadingPlaceholder = true,
    this.fallbackIcon,
  });

  static const _fadeDuration = Duration(milliseconds: 180);

  List<sdk.Image> _usableImages(List<sdk.Image>? images) {
    if (images == null || images.isEmpty) return const [];
    return images.where((i) => i.url.trim().isNotEmpty).toList();
  }

  List<sdk.Image> _sizedImagesByWidth(List<sdk.Image> usableImages) {
    final sized = usableImages
        .where((i) => i.width != null && i.width! > 0)
        .toList();
    sized.sort((a, b) => a.width!.compareTo(b.width!));
    return sized;
  }

  // A request still in flight can fail, so only completed images count.
  bool _isDecoded(String url) {
    final status = PaintingBinding.instance.imageCache.statusForKey(
      CachedNetworkImageProvider(url),
    );
    return !status.pending && (status.keepAlive || status.live);
  }

  sdk.Image _imageForDisplaySize(
    BuildContext context,
    List<sdk.Image> usableImages,
  ) {
    final sized = _sizedImagesByWidth(usableImages);
    if (sized.isEmpty) return usableImages.first;
    final double? targetDp = width ?? height;
    if (targetDp == null) return sized.last;
    final mediaQuery = MediaQuery.maybeOf(context);
    final pixelRatio = mediaQuery?.devicePixelRatio ?? 2.0;
    final targetPx = targetDp * pixelRatio;
    for (final image in sized) {
      if (image.width! >= targetPx) return image;
    }
    return sized.last;
  }

  String? _cachedPreviewUrl(
    List<sdk.Image> usableImages,
    sdk.Image displayImage,
  ) {
    final displayWidth = displayImage.width;
    if (displayWidth == null) return null;
    for (final image in _sizedImagesByWidth(usableImages).reversed) {
      if (image.width! < displayWidth && _isDecoded(image.url)) {
        return image.url;
      }
    }
    return null;
  }

  List<String> _mosaicUrls(List<String> urls) {
    if (urls.length == 2) {
      return [urls[0], urls[1], urls[1], urls[0]];
    }
    if (urls.length == 3) {
      return [urls[0], urls[1], urls[2], urls[0]];
    }
    return urls.take(4).toList();
  }

  @override
  Widget build(BuildContext context) {
    final usableImages = _usableImages(images);
    Widget imageWidget;
    if (mediaType == MediaType.playlist && usableImages.length >= 2) {
      imageWidget = _buildMosaic(
        context,
        _mosaicUrls(usableImages.map((image) => image.url).toList()),
      );
    } else if (usableImages.isEmpty) {
      imageWidget = IconCover(
        icon: fallbackIcon ?? mediaType.defaultIcon,
        width: width,
        height: height,
      );
    } else {
      final displayImage = _imageForDisplaySize(context, usableImages);
      final previewUrl = _cachedPreviewUrl(usableImages, displayImage);
      imageWidget = CachedNetworkImage(
        imageUrl: displayImage.url,
        width: width,
        height: height,
        fit: fit,
        fadeInDuration: _fadeDuration,
        fadeOutDuration: _fadeDuration,
        placeholder: (_, _) => previewUrl == null
            ? _buildLoadingPlaceholder(context)
            : _buildPreviewImage(context, previewUrl),
        errorWidget: (_, _, _) => previewUrl == null
            ? IconCover(
                icon: fallbackIcon ?? mediaType.defaultIcon,
                width: width,
                height: height,
              )
            : _buildPreviewImage(context, previewUrl),
      );
    }
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: imageWidget);
    }
    return imageWidget;
  }

  Widget _buildPreviewImage(BuildContext context, String url) {
    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholder: (_, _) => _buildLoadingPlaceholder(context),
      errorWidget: (_, _, _) => IconCover(
        icon: fallbackIcon ?? mediaType.defaultIcon,
        width: width,
        height: height,
      ),
    );
  }

  Widget _buildMosaic(BuildContext context, List<String> urls) {
    return SizedBox(
      width: width,
      height: height,
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: _buildTileImage(context, urls[0])),
                Expanded(child: _buildTileImage(context, urls[1])),
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(child: _buildTileImage(context, urls[2])),
                Expanded(child: _buildTileImage(context, urls[3])),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTileImage(BuildContext context, String url) {
    return CachedNetworkImage(
      imageUrl: url,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      fadeInDuration: _fadeDuration,
      placeholder: (_, _) => _buildLoadingPlaceholder(context),
      errorWidget: (_, _, _) =>
          Container(color: context.colorScheme.surfaceContainerHighest),
    );
  }

  Widget _buildLoadingPlaceholder(BuildContext context) {
    if (!showLoadingPlaceholder) return const SizedBox.shrink();
    if (width == null || height == null) {
      return ShimmerBox.expand(borderRadius: borderRadius);
    }
    return ShimmerBox(
      width: width!,
      height: height!,
      borderRadius: borderRadius,
    );
  }
}
