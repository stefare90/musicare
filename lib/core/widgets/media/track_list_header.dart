import 'package:flutter/material.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/core/theme/theme_extension.dart';

class TrackListHeader extends StatelessWidget {
  static const double _buttonSize = 44.0;
  static const double _buttonGap = 8.0;

  final String? title;
  final VoidCallback? onPlayAll;
  final VoidCallback? onShuffle;

  const TrackListHeader({
    super.key,
    this.title,
    this.onPlayAll,
    this.onShuffle,
  });

  bool get _hasTitle => title != null && title!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final hasActions = onPlayAll != null || onShuffle != null;
    if (!_hasTitle && !hasActions) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: _hasTitle
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          if (_hasTitle)
            Expanded(
              child: Text(title!, style: context.textTheme.titleLarge),
            ),
          if (_hasTitle && hasActions) const SizedBox(width: _buttonGap),
          if (onPlayAll != null)
            _HeaderActionButton(
              icon: Icons.play_arrow_rounded,
              tooltip: context.l10n.playAll,
              backgroundColor: context.colorScheme.primary,
              foregroundColor: context.colorScheme.onPrimary,
              onPressed: onPlayAll!,
            ),
          if (onPlayAll != null && onShuffle != null)
            const SizedBox(width: _buttonGap),
          if (onShuffle != null)
            _HeaderActionButton(
              icon: Icons.shuffle_rounded,
              tooltip: context.l10n.shuffle,
              backgroundColor: context.colorScheme.primary.withValues(
                alpha: 0.16,
              ),
              foregroundColor: context.colorScheme.primary,
              onPressed: onShuffle!,
            ),
        ],
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onPressed;

  const _HeaderActionButton({
    required this.icon,
    required this.tooltip,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon),
      iconSize: 22,
      style: IconButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        fixedSize: const Size(
          TrackListHeader._buttonSize,
          TrackListHeader._buttonSize,
        ),
        shape: const CircleBorder(),
        padding: EdgeInsets.zero,
      ),
      tooltip: tooltip,
      onPressed: onPressed,
    );
  }
}
