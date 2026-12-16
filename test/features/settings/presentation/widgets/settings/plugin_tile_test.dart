import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:music_are/features/settings/presentation/widgets/settings/plugin_tile.dart';

void main() {
  testWidgets('an uninstalled plugin row opens its detail page', (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(
            body: PluginTile(type: PluginType.lyrics),
          ),
        ),
        GoRoute(
          path: '/settings/plugin/:type',
          builder: (_, state) =>
              Scaffold(body: Text('detail ${state.pathParameters['type']}')),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    final tile = tester.widget<ListTile>(find.byType(ListTile));
    expect((tile.title as Text).data, 'Not configured');
    expect((tile.subtitle as Text).data, 'Lyrics');
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);

    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();

    expect(find.text('detail lyrics'), findsOneWidget);
  });
}
