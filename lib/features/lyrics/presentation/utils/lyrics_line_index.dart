import 'package:musicare_host_sdk/lyrics.dart' show LyricsLine;

int lyricsLineIndexAt(List<LyricsLine> lines, Duration position) {
  var index = -1;
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].timeMs > position.inMilliseconds) break;
    if (lines[i].text.trim().isNotEmpty) index = i;
  }
  return index;
}
