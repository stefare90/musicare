abstract class AppRoutes {
  static const String home = '/';
  static const String pluginSetup = '/plugin-setup';
  static const String welcome = '/welcome';
  static const String search = '/search';
  static const String library = '/library';
  static const String lyrics = '/lyrics';

  static const String playlistSegment = 'playlist';
  static const String albumSegment = 'album';
  static const String artistSegment = 'artist';

  static const String playlist = '/$playlistSegment';
  static const String album = '/$albumSegment';
  static const String artist = '/$artistSegment';

  static const String likedSegment = 'liked';
  static const String downloadsSegment = 'downloads';
  static const String likedTracks = '$library/$likedSegment';
  static const String downloads = '$library/$downloadsSegment';

  static const String settings = '/settings';
  static const String pluginTypeParam = 'type';
  static const String settingsPluginSegment = 'plugin/:$pluginTypeParam';
  static const String settingsPlugin = '$settings/plugin';
  static const String settingsPluginPickSegment = 'pick';
  static String settingsPluginPick(String type) =>
      '$settingsPlugin/$type/$settingsPluginPickSegment';
  static const String settingsAboutSegment = 'about';
  static const String settingsAbout = '$settings/$settingsAboutSegment';
  static const String settingsUpdateSegment = 'update';
  static const String settingsUpdate = '$settings/$settingsUpdateSegment';
  static const String settingsLogsSegment = 'logs';
  static const String settingsLogs = '$settings/$settingsLogsSegment';
}
