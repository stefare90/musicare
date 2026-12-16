import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/features/plugin/management/presentation/cubit/plugin_manager_cubit.dart';
import 'package:music_are/features/plugin/shared/presentation/cubit/plugin_session_cubit.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_manifest.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';
import 'package:music_are/features/plugin/shared/data/services/plugin_catalog.dart';
import 'package:music_are/features/settings/presentation/pages/plugin_picker_page.dart';

import '../../../../helpers/audio_source_test_helpers.dart';
import '../../../../helpers/error_presentation_test_helpers.dart';
import '../../../../helpers/metadata_plugin_test_helpers.dart';
import '../../../../helpers/plugin_catalog_test_helpers.dart';
import '../../../../helpers/plugin_manager_test_helpers.dart';
import '../../../../helpers/plugin_session_cubit_test_helpers.dart';

PluginManifest otherManifest() => PluginManifest(
  id: 'org.musicare.metadata.other',
  packageId: 'other_plugin',
  type: 'metadata',
  name: 'Other Provider',
  version: '2.0.0',
  pluginSdkVersion: '6.0.0',
  author: 'Tester',
  description: 'Another metadata provider',
);

void main() {
  final sl = GetIt.instance;

  late MockPluginCatalog catalog;
  late PluginManifest installed;
  late PluginManagerCubit management;

  setUpAll(() {
    registerFallbackValue(PluginType.metadata);
    registerFallbackValue(otherManifest());
  });

  setUp(() async {
    await sl.reset();
    registerTestErrorPresentation();
    catalog = MockPluginCatalog();
    sl.registerSingleton<PluginCatalog>(catalog);
    when(() => catalog.reload()).thenAnswer((_) async {});

    installed = testPluginManifest();
    management = buildMockPluginManagerCubit(
      state: testManagerState(
        metadataSlot: testPluginSlot(installed: installed),
      ),
    );
  });

  tearDown(() async {
    await sl.reset();
  });

  Widget buildHost({bool hasInstalled = true}) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<PluginManagerCubit>.value(value: management),
        BlocProvider<PluginSessionCubit>.value(
          value: buildTestPluginSessionCubit(
            metadata: hasInstalled ? testRuntimeLoaded(installed) : null,
            audioSource: testRuntimeLoaded(testAudioSourceManifest()),
          ),
        ),
      ],
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: TextButton(
                  onPressed: () => context.push('/replace'),
                  child: const Text('open replace'),
                ),
              ),
            ),
            GoRoute(
              path: '/replace',
              builder: (context, state) =>
                  const PluginPickerPage(type: PluginType.metadata),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> openPage(WidgetTester tester) async {
    await tester.pumpWidget(buildHost());
    await tester.tap(find.text('open replace'));
    await tester.pumpAndSettle();
  }

  testWidgets('lists the catalog plugins with description and action', (
    tester,
  ) async {
    final other = otherManifest();
    when(
      () => catalog.latest(PluginType.metadata),
    ).thenAnswer((_) async => {installed.id: installed, other.id: other});

    await openPage(tester);

    expect(find.text('Replace plugin'), findsOneWidget);
    expect(find.text('Metadata plugins on GitHub'), findsOneWidget);
    expect(find.text('Test Provider'), findsOneWidget);
    expect(find.text('Another metadata provider'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Replace…'), findsOneWidget);
  });

  testWidgets('a missing plugin gets the install title', (tester) async {
    management = buildMockPluginManagerCubit(state: testManagerState());
    when(
      () => catalog.latest(PluginType.metadata),
    ).thenAnswer((_) async => {});

    await tester.pumpWidget(buildHost(hasInstalled: false));
    await tester.tap(find.text('open replace'));
    await tester.pumpAndSettle();

    expect(find.text('Install plugin'), findsOneWidget);
    expect(find.text('Replace plugin'), findsNothing);
  });

  testWidgets('confirms the choice, applies it and closes the page', (
    tester,
  ) async {
    final other = otherManifest();
    when(
      () => catalog.latest(PluginType.metadata),
    ).thenAnswer((_) async => {installed.id: installed, other.id: other});
    when(
      () => management.change(PluginType.metadata, other),
    ).thenAnswer((_) async {});

    await openPage(tester);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Replace…'));
    await tester.pumpAndSettle();

    expect(find.text('Replace plugin?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(ElevatedButton, 'Replace…'),
      ),
    );
    await tester.pumpAndSettle();

    verify(() => management.change(PluginType.metadata, other)).called(1);
    expect(find.text('Replace plugin'), findsNothing);
    expect(find.text('open replace'), findsOneWidget);
  });

  testWidgets('keeps the page open when the replacement fails', (tester) async {
    final other = otherManifest();
    when(
      () => catalog.latest(PluginType.metadata),
    ).thenAnswer((_) async => {installed.id: installed, other.id: other});
    when(
      () => management.change(PluginType.metadata, other),
    ).thenAnswer((_) async {});
    when(() => management.state).thenReturn(
      testManagerState(
        metadataSlot: testPluginSlot(
          installed: installed,
          error: TimeoutException('timeout'),
        ),
      ),
    );

    await openPage(tester);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Replace…'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(ElevatedButton, 'Replace…'),
      ),
    );
    await tester.pumpAndSettle();

    verify(() => management.change(PluginType.metadata, other)).called(1);
    expect(find.text('Replace plugin'), findsOneWidget);
  });

  testWidgets('shows the empty state when the catalog has no plugins', (
    tester,
  ) async {
    when(() => catalog.latest(PluginType.metadata)).thenAnswer((_) async => {});

    await openPage(tester);

    expect(
      find.text('No plugins found on GitHub tagged with "musicare-plugin".'),
      findsOneWidget,
    );
  });

  testWidgets('shows the error and retries the catalog request', (
    tester,
  ) async {
    final other = otherManifest();
    var calls = 0;
    when(() => catalog.latest(PluginType.metadata)).thenAnswer((_) async {
      if (calls++ == 0) throw TimeoutException('timeout');
      return {installed.id: installed, other.id: other};
    });

    await openPage(tester);

    expect(
      find.text('Connection timed out. Please try again.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Other Provider'), findsOneWidget);
    expect(find.text('Connection timed out. Please try again.'), findsNothing);
  });

  testWidgets('shows a spinner while the catalog is loading', (tester) async {
    final completer = Completer<Map<String, PluginManifest>>();
    when(
      () => catalog.latest(PluginType.metadata),
    ).thenAnswer((_) => completer.future);

    await tester.pumpWidget(buildHost());
    await tester.tap(find.text('open replace'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete({installed.id: installed});
    await tester.pumpAndSettle();

    expect(find.text('Test Provider'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
