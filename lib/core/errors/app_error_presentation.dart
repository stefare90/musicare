import 'package:music_are/core/errors/error_presentation.dart';
import 'package:music_are/core/errors/system_error_table.dart';
import 'package:music_are/features/player/presentation/errors/audio_error_table.dart';
import 'package:music_are/features/plugin/metadata/presentation/errors/metadata_error_table.dart';
import 'package:music_are/features/plugin/shared/presentation/errors/plugin_error_table.dart';
import 'package:music_are/features/lyrics/presentation/errors/lyrics_error_table.dart';
import 'package:music_are/features/plugin/shared/presentation/errors/runtime_error_table.dart';
import 'package:music_are/features/update/presentation/errors/app_update_error_table.dart';

const ErrorPresentation appErrorPresentation = ErrorPresentation([
  MetadataErrorTable(),
  AudioErrorTable(),
  LyricsErrorTable(),
  RuntimeErrorTable(),
  SystemErrorTable(),
  PluginErrorTable(),
  UpdateErrorTable(),
]);
