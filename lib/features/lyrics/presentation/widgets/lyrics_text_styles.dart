import 'package:flutter/material.dart';
import 'package:music_are/core/theme/theme_extension.dart';

const double lyricsNonCurrentWidthFactor = 18.0 / 26.0;

TextStyle lyricsOriginalStyle(BuildContext context, {required bool current}) {
  final base = (context.textTheme.bodyLarge ?? const TextStyle()).copyWith(
    letterSpacing: 0.0,
    wordSpacing: 0.0,
  );
  final size = current ? 26.0 : 18.0;
  return base.copyWith(
    fontSize: size,
    height: 32.0 / size,
    fontWeight: FontWeight.w700,
    color: current
        ? context.colorScheme.primary
        : context.colorScheme.onSurface,
  );
}

TextStyle lyricsTranslationStyle(BuildContext context, {required bool current}) {
  final base = (context.textTheme.bodyLarge ?? const TextStyle()).copyWith(
    letterSpacing: 0.0,
    wordSpacing: 0.0,
  );
  return base.copyWith(
    fontSize: 16.0,
    height: 20.0 / 16.0,
    fontWeight: FontWeight.w400,
    color: current
        ? Color.lerp(context.colorScheme.primary, Colors.black, 0.25)
        : context.colorScheme.onSurfaceVariant,
  );
}
