import 'package:flutter/material.dart';
import 'package:music_are/features/lyrics/presentation/widgets/lyrics_text_styles.dart';
import 'package:musicare_host_sdk/lyrics.dart' show Lyrics;

class PlainLyricsList extends StatelessWidget {
  final Lyrics original;
  final Lyrics? translation;
  final ScrollController scrollController;

  const PlainLyricsList({
    super.key,
    required this.original,
    this.translation,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final originalLines = _plainLines(original.plainText);
    final translatedRaw = translation == null
        ? null
        : _plainLines(translation!.plainText);
    final translatedLines =
        translatedRaw != null && translatedRaw.length == originalLines.length
        ? translatedRaw
        : null;
    final originalStyle = lyricsOriginalStyle(context, current: false);
    final translationStyle = lyricsTranslationStyle(context, current: false);

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = constraints.maxHeight / 2;
        return SingleChildScrollView(
          controller: scrollController,
          padding: EdgeInsets.fromLTRB(24.0, padding, 24.0, padding + 80.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < originalLines.length; i++)
                _plainLine(
                  originalLines[i],
                  translatedLines?[i] ?? '',
                  originalStyle,
                  translationStyle,
                ),
            ],
          ),
        );
      },
    );
  }

}

List<String> _plainLines(String text) {
  final lines = text.split('\n').map((line) => line.trimRight()).toList();
  while (lines.isNotEmpty && lines.last.trim().isEmpty) {
    lines.removeLast();
  }
  return lines;
}

Widget _plainLine(
  String source,
  String target,
  TextStyle originalStyle,
  TextStyle translationStyle,
) {
  final hasSource = source.trim().isNotEmpty;
  final hasTarget = target.trim().isNotEmpty;
  if (!hasSource && !hasTarget) {
    return const SizedBox(height: 14.0);
  }
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 10.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasSource)
          FractionallySizedBox(
            widthFactor: lyricsNonCurrentWidthFactor,
            alignment: Alignment.center,
            child: Text(
              source,
              textAlign: TextAlign.center,
              style: originalStyle,
            ),
          ),
        if (hasSource && hasTarget) const SizedBox(height: 2.0),
        if (hasTarget)
          Text(
            target,
            textAlign: TextAlign.center,
            style: translationStyle,
          ),
      ],
    ),
  );
}
