import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_are/core/errors/app_error_presentation.dart';
import 'package:music_are/core/errors/error_table.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/l10n/app_localizations_en.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/features/lyrics/presentation/errors/lyrics_error_table.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:music_are/features/plugin/shared/presentation/cubit/plugin_session_cubit.dart';
import 'package:musicare_host_sdk/lyrics.dart';
import 'package:musicare_host_sdk/metadata.dart' show MetadataNotFoundException;

import '../../../../helpers/plugin_session_cubit_test_helpers.dart';

void main() {
  const table = LyricsErrorTable();
  final l10n = AppLocalizationsEn();

  const variants = [
    LyricsAuthRequiredException('sign in'),
    LyricsNotFoundException('missing'),
    LyricsRateLimitedException('slow down'),
    LyricsTransportException('timed out'),
    LyricsInvalidArgumentException('bad argument'),
    LyricsUnsupportedException('unsupported'),
    LyricsInternalException('boom'),
  ];

  test('every protocol variant has a non-empty text', () {
    for (final error in variants) {
      final spec = table.describe(error, l10n);
      expect(spec, isNotNull, reason: '$error');
      expect(spec!.text, isNotEmpty, reason: '$error');
    }
  });

  test('keeps the provider detail for transport errors', () {
    final spec = table.describe(
      const LyricsTransportException('Call "lyrics.get_lyrics" timed out'),
      l10n,
    );

    expect(
      spec!.text,
      'Network error occurred: Call "lyrics.get_lyrics" timed out',
    );
  });

  test('keeps the provider cause for auth-required errors', () {
    const cause = 'your lyrics account needs attention';
    final spec = table.describe(
      const LyricsAuthRequiredException(cause),
      l10n,
    );

    expect(spec!.text, cause);
  });

  test('falls back to the localized text when auth-required has no cause', () {
    final spec = table.describe(const LyricsAuthRequiredException(''), l10n);

    expect(spec!.text, 'Sign-in required.');
  });

  test('responds null to errors from another domain', () {
    expect(
      table.describe(const MetadataNotFoundException('missing'), l10n),
      isNull,
    );
    expect(
      table.describe(Exception('boom'), l10n),
      isNull,
    );
  });

  test('only auth-required is notifiable and offers the sign-in action', () {
    final auth = table.describe(
      const LyricsAuthRequiredException('sign in'),
      l10n,
    );
    final missing = table.describe(const LyricsNotFoundException('x'), l10n);

    expect(auth!.action, isNotNull);
    expect(missing!.action, isNull);
    expect(
      table.notifies(const LyricsAuthRequiredException('sign in')),
      isTrue,
    );
    expect(table.notifies(const LyricsNotFoundException('x')), isFalse);
  });

  testWidgets('the sign-in action opens the lyrics login', (tester) async {
    late BuildContext context;
    final pluginTypes = <PluginType>[];
    final plugins = buildTestPluginSessionCubit()
      ..onSignIn = pluginTypes.add;

    await tester.pumpWidget(
      BlocProvider<PluginSessionCubit>.value(
        value: plugins,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (ctx) {
              context = ctx;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    final spec = table.describe(
      const LyricsAuthRequiredException('sign in'),
      context.l10n,
    )!;
    final action = spec.action!(context);

    expect(action.label, 'Sign in');
    action.onAction();
    expect(pluginTypes, [PluginType.lyrics]);
  });

  testWidgets('a translation failure offers Retry', (tester) async {
    final failure = LyricsTranslationFailure(
      Exception('offline'),
      onRetry: () {},
    );
    late BuildContext context;
    late ErrorSpec? spec;

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (ctx) {
            context = ctx;
            spec = appErrorPresentation.describe(failure, ctx.l10n);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(spec?.text, 'Translation failed');
    final action = spec?.action?.call(context);
    expect(action?.label, 'Retry');
    expect(action?.onAction, isNotNull);
  });
}
