import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicare_host_sdk/metadata.dart' as sdk;
import 'package:music_are/core/models/media_type.dart';
import 'package:music_are/core/widgets/media/cover_fallback.dart';
import 'package:music_are/core/widgets/media/media_cover_image.dart';
import 'package:music_are/core/widgets/skeletons/shimmer_box.dart';

void main() {
  Widget buildTestableWidget({required MediaCoverImage child}) {
    return MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('MediaCoverImage Widget Tests', () {
    testWidgets(
      'renders default music note icon when images are null and mediaType is unknown',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            child: const MediaCoverImage(
              images: null,
              mediaType: MediaType.unknown,
            ),
          ),
        );

        expect(find.byIcon(Icons.music_note_rounded), findsOneWidget);
        expect(find.byType(CachedNetworkImage), findsNothing);
      },
    );

    testWidgets(
      'renders specific icon for passed mediaType when images list is empty',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            child: const MediaCoverImage(
              images: [],
              mediaType: MediaType.artist,
            ),
          ),
        );

        expect(find.byIcon(Icons.person_rounded), findsOneWidget);
        expect(find.byType(CachedNetworkImage), findsNothing);
      },
    );

    testWidgets('renders CachedNetworkImage when valid image URL is provided', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestableWidget(
          child: MediaCoverImage(
            images: [sdk.Image(url: 'https://example.com/cover.jpg')],
            mediaType: MediaType.track,
          ),
        ),
      );

      expect(find.byType(CachedNetworkImage), findsOneWidget);
    });

    testWidgets(
      'selects smallest image equal or greater than requested target size',
      (tester) async {
        final variants = [
          sdk.Image(
            url: 'https://example.com/small.jpg',
            width: 250,
            height: 250,
          ),
          sdk.Image(
            url: 'https://example.com/medium.jpg',
            width: 500,
            height: 500,
          ),
          sdk.Image(
            url: 'https://example.com/large.jpg',
            width: 1200,
            height: 1200,
          ),
        ];

        await tester.pumpWidget(
          buildTestableWidget(
            child: MediaCoverImage(
              images: variants,
              mediaType: MediaType.track,
              width: 44, // Miniatura -> Seleziona la prima >= 132px (250px)
              height: 44,
            ),
          ),
        );

        final imageWidget = tester.widget<CachedNetworkImage>(
          find.byType(CachedNetworkImage),
        );
        expect(imageWidget.imageUrl, equals('https://example.com/small.jpg'));
      },
    );

    testWidgets(
      'selects largest image when width and height are null and width metadata is present',
      (tester) async {
        final variants = [
          sdk.Image(
            url: 'https://example.com/small.jpg',
            width: 250,
            height: 250,
          ),
          sdk.Image(
            url: 'https://example.com/medium.jpg',
            width: 500,
            height: 500,
          ),
          sdk.Image(
            url: 'https://example.com/large.jpg',
            width: 1200,
            height: 1200,
          ),
        ];

        await tester.pumpWidget(
          buildTestableWidget(
            child: MediaCoverImage(
              images: variants,
              mediaType: MediaType.album,
            ),
          ),
        );

        final imageWidget = tester.widget<CachedNetworkImage>(
          find.byType(CachedNetworkImage),
        );
        expect(imageWidget.imageUrl, equals('https://example.com/large.jpg'));
      },
    );

    testWidgets(
      'falls back to first image when images do not have width metadata',
      (tester) async {
        final variants = [
          sdk.Image(url: 'https://example.com/first.jpg'),
          sdk.Image(url: 'https://example.com/second.jpg'),
        ];

        await tester.pumpWidget(
          buildTestableWidget(
            child: MediaCoverImage(
              images: variants,
              mediaType: MediaType.album,
            ),
          ),
        );

        final imageWidget = tester.widget<CachedNetworkImage>(
          find.byType(CachedNetworkImage),
        );
        expect(imageWidget.imageUrl, equals('https://example.com/first.jpg'));
      },
    );

    testWidgets('shows a shimmer placeholder while the image loads', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestableWidget(
          child: MediaCoverImage(
            images: [sdk.Image(url: 'https://example.com/cover.jpg')],
            mediaType: MediaType.track,
          ),
        ),
      );

      expect(find.byType(ShimmerBox), findsOneWidget);
      expect(find.byType(CachedNetworkImage), findsOneWidget);
    });

    testWidgets('wraps image in ClipRRect when borderRadius is provided', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestableWidget(
          child: MediaCoverImage(
            images: [sdk.Image(url: 'https://example.com/cover.jpg')],
            mediaType: MediaType.track,
            borderRadius: const BorderRadius.all(Radius.circular(16.0)),
          ),
        ),
      );

      expect(find.byType(ClipRRect), findsOneWidget);
      final clipRRect = tester.widget<ClipRRect>(find.byType(ClipRRect));
      expect(
        clipRRect.borderRadius,
        equals(const BorderRadius.all(Radius.circular(16.0))),
      );
    });
  });

  group('MediaCoverImage cache-aware selection', () {
    final variants = [
      sdk.Image(url: 'https://example.com/250.jpg', width: 250, height: 250),
      sdk.Image(url: 'https://example.com/500.jpg', width: 500, height: 500),
      sdk.Image(url: 'https://example.com/1200.jpg', width: 1200, height: 1200),
    ];

    List<CachedNetworkImage> covers(WidgetTester tester) => tester
        .widgetList<CachedNetworkImage>(find.byType(CachedNetworkImage))
        .toList();

    List<String> coverUrls(WidgetTester tester) =>
        covers(tester).map((cover) => cover.imageUrl).toList();

    CachedNetworkImage coverWithUrl(WidgetTester tester, String url) =>
        covers(tester).firstWhere((cover) => cover.imageUrl == url);

    Future<void> primeImageCache(WidgetTester tester, String url) async {
      final image = await tester.runAsync(
        () => createTestImage(width: 1, height: 1),
      );
      PaintingBinding.instance.imageCache.putIfAbsent(
        CachedNetworkImageProvider(url),
        () => OneFrameImageStreamCompleter(
          SynchronousFuture(ImageInfo(image: image!)),
        ),
      );
    }

    Future<void> pumpCover(
      WidgetTester tester, {
      required double side,
      bool showLoadingPlaceholder = true,
    }) async {
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        buildTestableWidget(
          child: MediaCoverImage(
            images: variants,
            mediaType: MediaType.track,
            width: side,
            height: side,
            showLoadingPlaceholder: showLoadingPlaceholder,
          ),
        ),
      );
    }

    setUp(() {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    });

    tearDown(() {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    });

    testWidgets('requests the space-based image when nothing is decoded', (
      tester,
    ) async {
      await pumpCover(tester, side: 400);
      expect(coverUrls(tester), equals(['https://example.com/1200.jpg']));

      await pumpCover(tester, side: 100);
      expect(coverUrls(tester), equals(['https://example.com/500.jpg']));
    });

    testWidgets(
      'keeps requesting the space-based image above a smaller decoded one',
      (tester) async {
        await primeImageCache(tester, 'https://example.com/250.jpg');

        await pumpCover(tester, side: 400);

        final urls = coverUrls(tester);
        expect(urls.first, equals('https://example.com/1200.jpg'));
        expect(urls, contains('https://example.com/250.jpg'));

        final main = coverWithUrl(tester, 'https://example.com/1200.jpg');
        final context = tester.element(find.byType(MediaCoverImage));
        final placeholder = main.placeholder!(context, main.imageUrl);
        expect(placeholder, isA<CachedNetworkImage>());
        expect(
          (placeholder as CachedNetworkImage).imageUrl,
          equals('https://example.com/250.jpg'),
        );

        final onError = main.errorWidget!(
          context,
          main.imageUrl,
          Exception('network'),
        );
        expect(onError, isA<CachedNetworkImage>());
        expect(
          (onError as CachedNetworkImage).imageUrl,
          equals('https://example.com/250.jpg'),
        );
      },
    );

    testWidgets(
      'uses the largest decoded variant below the target as the preview',
      (tester) async {
        await primeImageCache(tester, 'https://example.com/250.jpg');
        await primeImageCache(tester, 'https://example.com/500.jpg');

        await pumpCover(tester, side: 400);

        expect(
          coverUrls(tester),
          equals([
            'https://example.com/1200.jpg',
            'https://example.com/500.jpg',
          ]),
        );
      },
    );

    testWidgets(
      'needs no preview when the requested image is already decoded',
      (tester) async {
        await primeImageCache(tester, 'https://example.com/250.jpg');
        await primeImageCache(tester, 'https://example.com/500.jpg');

        await pumpCover(tester, side: 100);

        expect(coverUrls(tester), equals(['https://example.com/500.jpg']));
      },
    );

    testWidgets('ignores decoded variants larger than the requested image', (
      tester,
    ) async {
      await primeImageCache(tester, 'https://example.com/1200.jpg');

      await pumpCover(tester, side: 100);

      expect(coverUrls(tester), equals(['https://example.com/500.jpg']));
    });

    testWidgets('fades the preview out with the image, not a second later', (
      tester,
    ) async {
      await primeImageCache(tester, 'https://example.com/250.jpg');

      await pumpCover(tester, side: 400);

      final main = coverWithUrl(tester, 'https://example.com/1200.jpg');
      expect(main.fadeInDuration, equals(const Duration(milliseconds: 180)));
      expect(main.fadeOutDuration, equals(main.fadeInDuration));
    });

    testWidgets(
      'falls back to the placeholder artwork when nothing is decoded',
      (tester) async {
        await pumpCover(tester, side: 400);

        final main = covers(tester).single;
        final context = tester.element(find.byType(MediaCoverImage));
        final onError = main.errorWidget!(
          context,
          main.imageUrl,
          Exception('network'),
        );
        expect(onError, isA<CoverFallback>());
      },
    );

    testWidgets('shows no shimmer when showLoadingPlaceholder is false', (
      tester,
    ) async {
      await pumpCover(tester, side: 400, showLoadingPlaceholder: false);

      expect(covers(tester), hasLength(1));
      expect(find.byType(ShimmerBox), findsNothing);
    });

    testWidgets('falls back when every image URL is blank', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          child: const MediaCoverImage(
            images: [
              sdk.Image(url: '   ', width: 250),
              sdk.Image(url: '', width: 500),
            ],
            mediaType: MediaType.track,
            width: 400,
            height: 400,
          ),
        ),
      );

      expect(find.byType(CoverFallback), findsOneWidget);
      expect(find.byType(CachedNetworkImage), findsNothing);
    });
  });
}
