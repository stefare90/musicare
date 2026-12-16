import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_are/features/player/presentation/cubit/player_cubit.dart';
import 'package:music_are/features/player/presentation/cubit/player_state.dart';
import 'package:music_are/features/lyrics/presentation/widgets/lyrics_text_styles.dart';
import 'package:music_are/features/lyrics/presentation/utils/lyrics_line_index.dart';
import 'package:musicare_host_sdk/lyrics.dart' show Lyrics, LyricsLine;

class SyncedLyricsList extends StatelessWidget {
  final Lyrics original;
  final Lyrics? translation;
  final bool canSeek;
  final ScrollController scrollController;

  const SyncedLyricsList({
    super.key,
    required this.original,
    this.translation,
    required this.canSeek,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final lines = original.syncedLines;
    final translatedLines =
        translation != null &&
            translation!.syncedLines.length == lines.length
        ? translation!.syncedLines
        : null;

    return BlocBuilder<PlayerCubit, PlayerState>(
      buildWhen: (previous, next) =>
          lyricsLineIndexAt(lines, previous.position) !=
          lyricsLineIndexAt(lines, next.position),
      builder: (context, playerState) {
        return _SyncedLyricsList(
          lines: lines,
          translations: translatedLines,
          currentIndex: lyricsLineIndexAt(lines, playerState.position),
          canSeek: canSeek,
          scrollController: scrollController,
          onSeek: (line) =>
              context.read<PlayerCubit>().seek(Duration(milliseconds: line.timeMs)),
        );
      },
    );
  }
}

class _SyncedLyricsList extends StatefulWidget {
  final List<LyricsLine> lines;
  final List<LyricsLine>? translations;
  final int currentIndex;
  final bool canSeek;
  final ScrollController scrollController;
  final ValueChanged<LyricsLine> onSeek;

  const _SyncedLyricsList({
    required this.lines,
    this.translations,
    required this.currentIndex,
    required this.canSeek,
    required this.scrollController,
    required this.onSeek,
  });

  @override
  State<_SyncedLyricsList> createState() => _SyncedLyricsListState();
}

class _SyncedLyricsListState extends State<_SyncedLyricsList> {
  late List<GlobalKey> _keys;
  bool _userScrolling = false;

  @override
  void initState() {
    super.initState();
    _keys = _newKeys();
    _scheduleCenter(reset: true);
  }

  @override
  void didUpdateWidget(covariant _SyncedLyricsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.lines, oldWidget.lines)) {
      _keys = _newKeys();
      _scheduleCenter(reset: true);
      return;
    }
    if (!_userScrolling &&
        (!identical(widget.translations, oldWidget.translations) ||
            widget.currentIndex != oldWidget.currentIndex)) {
      _scheduleCenter(reset: widget.currentIndex < 0);
    }
  }

  List<GlobalKey> _newKeys() =>
      List.generate(widget.lines.length, (_) => GlobalKey());

  void _scheduleCenter({bool reset = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = widget.scrollController;
      if (!controller.hasClients) return;
      final index = widget.currentIndex;
      if (index < 0 || index >= _keys.length) {
        if (reset) controller.jumpTo(controller.position.minScrollExtent);
        return;
      }
      final target = _keys[index].currentContext;
      if (target == null) return;
      final targetBox = target.findRenderObject() as RenderBox?;
      final viewportBox =
          controller.position.context.storageContext.findRenderObject()
              as RenderBox?;
      if (targetBox == null || viewportBox == null) return;
      final position = controller.position;
      final top =
          targetBox.localToGlobal(Offset.zero, ancestor: viewportBox).dy +
          position.pixels;
      final destination =
          (top - (position.viewportDimension - targetBox.size.height) / 2)
              .clamp(position.minScrollExtent, position.maxScrollExtent);
      controller.animateTo(
        destination,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _userScrolling = true;
    } else if (notification is ScrollEndNotification) {
      _userScrolling = false;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = constraints.maxHeight / 2;
        return NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: SingleChildScrollView(
            controller: widget.scrollController,
            padding: EdgeInsets.only(top: padding, bottom: padding + 80.0),
            child: Column(
              children: [
                for (var index = 0; index < widget.lines.length; index++)
                  _line(context, index),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _line(BuildContext context, int index) {
    final line = widget.lines[index];
    if (line.text.trim().isEmpty) {
      return SizedBox(key: _keys[index], height: 14.0);
    }

    final current = index == widget.currentIndex;
    final translated = widget.translations?[index];

    final originalStyle = lyricsOriginalStyle(context, current: current);
    final translationStyle = lyricsTranslationStyle(context, current: current);

    return InkWell(
      onTap: widget.canSeek ? () => widget.onSeek(line) : null,
      borderRadius: BorderRadius.circular(12.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 24.0,
          vertical: 10.0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FractionallySizedBox(
              widthFactor: current ? 1.0 : lyricsNonCurrentWidthFactor,
              alignment: Alignment.center,
              child: Text(
                line.text,
                key: _keys[index],
                textAlign: TextAlign.center,
                style: originalStyle,
              ),
            ),
            if (translated != null && translated.text.trim().isNotEmpty) ...[
              const SizedBox(height: 2.0),
              Text(
                translated.text,
                textAlign: TextAlign.center,
                style: translationStyle,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
