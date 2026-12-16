import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/core/l10n/language_label_extension.dart';
import 'package:music_are/core/theme/theme_extension.dart';
import 'package:music_are/features/lyrics/presentation/cubit/lyrics_cubit.dart';
import 'package:music_are/features/lyrics/presentation/cubit/lyrics_state.dart';

const String _translationNone = '__none__';

class LyricsTranslationButton extends StatelessWidget {
  final LyricsState state;

  const LyricsTranslationButton({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LyricsCubit>();
    final enabled = state.translationEnabled;
    final background = enabled
        ? context.colorScheme.primary
        : context.colorScheme.surfaceContainerHigh;
    final foreground = enabled
        ? context.colorScheme.onPrimary
        : context.colorScheme.onSurfaceVariant;

    return PopupMenuButton<String>(
      tooltip: context.l10n.lyricsTranslate,
      onSelected: (value) async {
        if (value == _translationNone) {
          await cubit.setTranslationEnabled(false);
          return;
        }
        await cubit.setLanguage(value);
        await cubit.setTranslationEnabled(true);
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          height: 36.0,
          child: Text(
            context.l10n.lyricsTranslate,
            style: context.textTheme.labelLarge?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: _translationNone,
          child: Row(
            children: [
              if (!enabled)
                const Icon(Icons.check_rounded, size: 18)
              else
                const SizedBox(width: 18),
              const SizedBox(width: 12),
              Text(context.l10n.lyricsTranslationNone),
            ],
          ),
        ),
        for (final code in state.languages)
          PopupMenuItem<String>(
            value: code,
            child: Row(
              children: [
                if (enabled && code == state.targetLanguage)
                  const Icon(Icons.check_rounded, size: 18)
                else
                  const SizedBox(width: 18),
                const SizedBox(width: 12),
                Text(context.languageLabel(code)),
              ],
            ),
          ),
      ],
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 52.0,
        padding: const EdgeInsets.symmetric(horizontal: 14.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26.0),
          color: background,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.translate_rounded, color: foreground, size: 18.0),
            if (enabled) ...[
              const SizedBox(width: 6.0),
              if (state.translationLoading)
                SizedBox(
                  width: 16.0,
                  height: 16.0,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.0,
                    color: foreground,
                  ),
                )
              else
                Text(
                  state.targetLanguage.toUpperCase(),
                  style: context.textTheme.labelLarge?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
