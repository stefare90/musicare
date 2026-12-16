import 'package:flutter_test/flutter_test.dart';
import 'package:music_are/core/log/app_log.dart';
import 'package:music_are/core/services/preferences_service.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_auth_state.dart';
import 'package:music_are/features/plugin/shared/data/services/plugin_auth_controller.dart';
import 'package:musicare_host_sdk/auth.dart';
import 'package:musicare_host_sdk/lyrics.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeLyricsCaller implements AuthCaller {
  final Map<String, dynamic> results = {};
  final Map<String, Object> errors = {};
  final List<String> calls = [];

  @override
  Future<dynamic> call(String method, [Map<String, dynamic>? args]) async {
    calls.add(method);
    final error = errors[method];
    if (error != null) throw error;
    return results[method];
  }
}

void main() {
  const pluginId = 'org.musicare.lyrics.lrclib';

  late FakeLyricsCaller caller;
  late PreferencesService preferences;
  late PluginAuthController controller;
  late AppLog log;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    caller = FakeLyricsCaller();
    preferences = PreferencesService(await SharedPreferences.getInstance());
    log = AppLog.instance;
    log.clear();
    controller = PluginAuthController(
      available: () => true,
      activePluginId: () => pluginId,
      flow: AuthFlow(
        caller: caller,
        presenter: const NoAuthPresenter(),
        toException: (error) =>
            LyricsPluginException.fromPayload(error.toJson()),
      ),
      preferences: preferences,
      isUnsupported: (error) => error is LyricsUnsupportedException,
    );
  });

  test('a lyrics plugin without auth becomes unavailable silently', () async {
    caller.errors['auth.status'] = const LyricsUnsupportedException(
      'unsupported',
    );

    await controller.refresh();

    expect(controller.authState.status, PluginAuthStatus.unavailable);
    expect(log.snapshot(), isEmpty);
    expect(caller.calls, ['auth.status']);
  });

  test('refresh signs in and caches the account under the active plugin', () async {
    caller.results['auth.status'] = {
      'state': 'authenticated',
      'authenticated': true,
      'account': {'id': 'listener', 'display_name': 'Listener'},
    };

    await controller.refresh();

    expect(controller.authState.status, PluginAuthStatus.signedIn);
    expect(controller.authState.account?.id, 'listener');
    expect(preferences.pluginAccount(pluginId)?.id, 'listener');
    expect(preferences.pluginAccount(pluginId)?.name, 'Listener');
  });

  test('a failed auth flow surfaces the lyrics provider reason', () async {
    caller.results['auth.start'] = {
      'state': 'failed',
      'authenticated': false,
      'error': {'code': 'auth_required', 'message': 'Sign in to lyrics'},
    };

    final error = await controller.authenticate().then<Object?>(
      (_) => null,
      onError: (Object error) => error,
    );

    expect(error, isA<LyricsAuthRequiredException>());
    expect(
      (error as LyricsAuthRequiredException).message,
      'Sign in to lyrics',
    );
  });
}
