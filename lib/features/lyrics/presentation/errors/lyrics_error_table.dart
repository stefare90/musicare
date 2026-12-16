import 'package:flutter/foundation.dart';
import 'package:music_are/core/errors/error_table.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:music_are/features/plugin/shared/presentation/utils/plugin_account_actions.dart';
import 'package:musicare_host_sdk/lyrics.dart';

class LyricsTranslationFailure implements Exception {
  final Object cause;
  final VoidCallback? onRetry;

  const LyricsTranslationFailure(this.cause, {this.onRetry});

  @override
  String toString() => 'LyricsTranslationFailure($cause)';
}

class LyricsErrorTable implements ErrorTable {
  const LyricsErrorTable();

  @override
  bool notifies(Object error) => error is LyricsAuthRequiredException;

  @override
  ErrorSpec? describe(Object error, AppLocalizations l10n) {
    if (error is LyricsTranslationFailure) {
      final retry = error.onRetry;
      return ErrorSpec(
        l10n.lyricsTranslationFailed,
        action: retry == null
            ? null
            : (_) => (label: l10n.retry, onAction: retry),
      );
    }
    if (error is! LyricsPluginException) return null;
    return switch (error) {
      LyricsAuthRequiredException(:final message) => ErrorSpec(
        message.isEmpty ? l10n.pluginErrorAuthRequired : message,
        action: (context) => (
          label: context.l10n.accountSignIn,
          onAction: () => PluginAccountActions.signIn(context, PluginType.lyrics),
        ),
      ),
      LyricsNotFoundException() => ErrorSpec(l10n.pluginErrorResourceNotFound),
      LyricsRateLimitedException() => ErrorSpec(l10n.pluginErrorRateLimited),
      LyricsTransportException(:final message) => ErrorSpec(
        '${l10n.pluginErrorNetwork}: $message',
      ),
      LyricsInvalidArgumentException() => ErrorSpec(
        l10n.pluginErrorInvalidArgument,
      ),
      LyricsUnsupportedException() => ErrorSpec(l10n.pluginErrorUnsupported),
      LyricsInternalException(:final message) => ErrorSpec(
        l10n.pluginErrorInternal(message),
      ),
    };
  }
}
